package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.ekyc.EkycProfile;
import com.wallet.modules.ekyc.EkycProfileRepository;
import com.wallet.modules.ekyc.EkycService;
import com.wallet.modules.ekyc.EkycStatus;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class EkycIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private EkycProfileRepository ekycProfileRepository;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private User testUser;
    private String jwtToken;

    @BeforeEach
    void setUp() {
        ekycProfileRepository.deleteAll();
        testUser = User.builder()
                .id(UUID.randomUUID())
                .phone("098" + (1000000 + (int) (Math.random() * 8999999)))
                .email("ekyc_user_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("TEST USER")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .ekycStatus("NONE")
                .build();
        testUser = userRepository.save(testUser);
        jwtToken = jwtTokenProvider.generateToken(testUser.getId(), testUser.getPhone());
    }

    @Test
    @DisplayName("1. Khởi tạo phiên eKYC thành công (POST /ekyc/sessions)")
    void testCreateEkycSessionSuccess() throws Exception {
        mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.ekycId").isNotEmpty())
                .andExpect(jsonPath("$.data.userId", is(testUser.getId().toString())))
                .andExpect(jsonPath("$.data.status", is("INITIATED")));
    }

    @Test
    @DisplayName("2. Upload ảnh đủ 3 slot (PUT /ekyc/{id}/images/FRONT, BACK, SELFIE)")
    void testUploadAllThreeImages() throws Exception {
        // Step 1: Create session
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();

        JsonNode sessionNode = objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data");
        UUID ekycId = UUID.fromString(sessionNode.path("ekycId").asText());

        // Step 2: Upload FRONT via multipart
        MockMultipartFile frontFile = new MockMultipartFile("file", "front.jpg", "image/jpeg", "front-content".getBytes());
        mockMvc.perform(multipart("/ekyc/{id}/images/FRONT", ekycId)
                        .file(frontFile)
                        .with(req -> { req.setMethod("PUT"); return req; })
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.slot", is("FRONT")))
                .andExpect(jsonPath("$.data.readyToSubmit", is(false)))
                .andExpect(jsonPath("$.data.missingSlots", hasSize(2)));

        // Step 3: Upload BACK via simulated JSON
        mockMvc.perform(put("/ekyc/{id}/images/BACK", ekycId)
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("imageUrl", "/uploads/mock_back.jpg"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.slot", is("BACK")))
                .andExpect(jsonPath("$.data.readyToSubmit", is(false)))
                .andExpect(jsonPath("$.data.missingSlots", hasSize(1)));

        // Step 4: Upload SELFIE via query param
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/mock_selfie.jpg", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.slot", is("SELFIE")))
                .andExpect(jsonPath("$.data.readyToSubmit", is(true)))
                .andExpect(jsonPath("$.data.missingSlots", empty()));
    }

    @Test
    @DisplayName("3. Test submit khi thiếu ảnh -> từ chối EKYC_IMAGE_QUALITY (422)")
    void testSubmitMissingImagesFails() throws Exception {
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        // Upload only FRONT
        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/front.jpg", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk());

        // Submit immediately
        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.EKYC_IMAGE_QUALITY.name())));
    }

    @Test
    @DisplayName("4. Test submit với ảnh mờ/lỗi -> từ chối EKYC_IMAGE_QUALITY (422)")
    void testSubmitWithBlurImageFails() throws Exception {
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/front_blur.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/BACK?imageUrl=/uploads/back.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/selfie.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.EKYC_IMAGE_QUALITY.name())));

        EkycProfile profile = ekycProfileRepository.findById(ekycId).orElseThrow();
        assertEquals(EkycStatus.REJECTED, profile.getStatus());
        assertNotNull(profile.getRejectionReason());
    }

    @Test
    @DisplayName("5. Test submit với ảnh reject -> từ chối EKYC_REJECTED (422)")
    void testSubmitWithRejectImageFails() throws Exception {
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/front.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/BACK?imageUrl=/uploads/back_reject.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/selfie.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.EKYC_REJECTED.name())));

        EkycProfile profile = ekycProfileRepository.findById(ekycId).orElseThrow();
        assertEquals(EkycStatus.REJECTED, profile.getStatus());
        assertNotNull(profile.getRejectionReason());
    }

    @Test
    @DisplayName("6. Test submit hợp lệ -> VERIFIED, cập nhật users.ekyc_status = 'VERIFIED'")
    void testSubmitValidSuccess() throws Exception {
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/valid_front.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/BACK?imageUrl=/uploads/valid_back.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/valid_selfie.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("VERIFIED")))
                .andExpect(jsonPath("$.data.idCardNumber", is("001200012345")))
                .andExpect(jsonPath("$.data.fullName", is("NGUYEN VAN A")))
                .andExpect(jsonPath("$.data.gender", is("NAM")))
                .andExpect(jsonPath("$.data.verifiedAt").isNotEmpty());

        // Check user in database
        User updatedUser = userRepository.findById(testUser.getId()).orElseThrow();
        assertEquals("VERIFIED", updatedUser.getEkycStatus());
        assertEquals("NGUYEN VAN A", updatedUser.getFullName());

        // Check profile in database
        EkycProfile profile = ekycProfileRepository.findById(ekycId).orElseThrow();
        assertEquals(EkycStatus.VERIFIED, profile.getStatus());
        assertEquals("001200012345", profile.getIdCardNumber());
        assertNotNull(profile.getIdCardNumberHash());
    }

    @Test
    @DisplayName("7. Test trùng số CCCD với tài khoản khác đã VERIFIED -> từ chối EKYC_REJECTED (422)")
    void testSubmitDuplicateIdCardFails() throws Exception {
        // Seed another user who already has VERIFIED with id_card_number "001200012345"
        User otherUser = User.builder()
                .id(UUID.randomUUID())
                .phone("097" + (1000000 + (int) (Math.random() * 8999999)))
                .email("other_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("OTHER VERIFIED USER")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .ekycStatus("VERIFIED")
                .build();
        otherUser = userRepository.save(otherUser);

        String idCardHash = EkycService.hashIdCardNumber("001200012345");
        EkycProfile otherProfile = EkycProfile.builder()
                .id(UUID.randomUUID())
                .userId(otherUser.getId())
                .idCardNumber("001200012345")
                .idCardNumberHash(idCardHash)
                .fullName("OTHER VERIFIED USER")
                .status(EkycStatus.VERIFIED)
                .verifiedAt(OffsetDateTime.now())
                .build();
        ekycProfileRepository.save(otherProfile);

        // Now testUser tries to submit and MockEkycProvider returns the same "001200012345"
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/valid_front.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/BACK?imageUrl=/uploads/valid_back.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/valid_selfie.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.EKYC_REJECTED.name())));
    }

    @Test
    @DisplayName("8. Test GET /ekyc/me và GET /ekyc/{id} trả về thông tin hồ sơ eKYC chính xác")
    void testGetMyEkycSuccess() throws Exception {
        // Create, upload, submit
        MvcResult sessionRes = mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andReturn();
        UUID ekycId = UUID.fromString(objectMapper.readTree(sessionRes.getResponse().getContentAsString()).path("data").path("ekycId").asText());

        mockMvc.perform(put("/ekyc/{id}/images/FRONT?imageUrl=/uploads/valid_front.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/BACK?imageUrl=/uploads/valid_back.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());
        mockMvc.perform(put("/ekyc/{id}/images/SELFIE?imageUrl=/uploads/valid_selfie.jpg", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        mockMvc.perform(post("/ekyc/{id}/submit", ekycId)
                .header("Authorization", "Bearer " + jwtToken)).andExpect(status().isOk());

        // Test GET /ekyc/me
        mockMvc.perform(get("/ekyc/me")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.id", is(ekycId.toString())))
                .andExpect(jsonPath("$.data.userId", is(testUser.getId().toString())))
                .andExpect(jsonPath("$.data.status", is("VERIFIED")))
                .andExpect(jsonPath("$.data.idCardNumber", is("001200012345")));

        // Test GET /ekyc/{id}
        mockMvc.perform(get("/ekyc/{id}", ekycId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.id", is(ekycId.toString())))
                .andExpect(jsonPath("$.data.status", is("VERIFIED")));
    }

    @Test
    @DisplayName("9. Chặn tạo session mới khi tài khoản đã VERIFIED")
    void testCreateSessionWhenAlreadyVerifiedFails() throws Exception {
        testUser.setEkycStatus("VERIFIED");
        userRepository.save(testUser);

        mockMvc.perform(post("/ekyc/sessions")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.VALIDATION_ERROR.name())));
    }
}
