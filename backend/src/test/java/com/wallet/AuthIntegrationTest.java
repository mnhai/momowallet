package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.auth.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.user.UserService;
import com.wallet.modules.user.dto.SetPinRequest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class AuthIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private UserService userService;

    @Autowired
    private StepUpService stepUpService;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @BeforeEach
    void setUp() {
        // Clear or prepare test users if needed
    }

    @Test
    @DisplayName("Flow 1: Full Registration Flow (Start -> Verify OTP -> Complete -> JWT returned)")
    void testRegisterFlow() throws Exception {
        String phone = "0987111222";
        RegisterStartRequest startReq = RegisterStartRequest.builder()
                .phone(phone)
                .fullName("Nguyen Van Test")
                .password("Password123!")
                .email("test1@wallet.vn")
                .build();

        // 1. Start registration
        MvcResult startResult = mockMvc.perform(post("/auth/register/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(startReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.registrationId", notNullValue()))
                .andExpect(jsonPath("$.data.challengeId", notNullValue()))
                .andReturn();

        JsonNode startNode = objectMapper.readTree(startResult.getResponse().getContentAsString());
        UUID regId = UUID.fromString(startNode.path("data").path("registrationId").asText());
        UUID challengeId = UUID.fromString(startNode.path("data").path("challengeId").asText());

        // 2. Verify challenge with OTP
        String otp = OtpService.getLastGeneratedOtp();
        assertNotNull(otp);

        VerifyChallengeRequest verifyReq = VerifyChallengeRequest.builder()
                .method("OTP")
                .code(otp)
                .build();

        MvcResult verifyResult = mockMvc.perform(post("/auth/challenges/" + challengeId + "/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.authToken", notNullValue()))
                .andReturn();

        JsonNode verifyNode = objectMapper.readTree(verifyResult.getResponse().getContentAsString());
        String authToken = verifyNode.path("data").path("authToken").asText();

        // 3. Complete registration
        RegisterCompleteRequest completeReq = RegisterCompleteRequest.builder()
                .registrationId(regId)
                .deviceId("device-test-01")
                .platform("ANDROID")
                .model("Pixel 8")
                .build();

        mockMvc.perform(post("/auth/register/complete")
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(completeReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.accessToken", notNullValue()))
                .andExpect(jsonPath("$.data.refreshToken", notNullValue()))
                .andExpect(jsonPath("$.data.user.phone", is(phone)))
                .andExpect(jsonPath("$.data.user.status", is("ACTIVE")));

        // 4. Duplicate phone fails with 409 CONFLICT
        mockMvc.perform(post("/auth/register/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(startReq)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.PHONE_ALREADY_EXISTS.name())));
    }

    @Test
    @DisplayName("Flow 2: Login flow with valid credentials -> returns JWT pair, and GET /me returns profile")
    void testLoginFlow() throws Exception {
        String phone = "0987333444";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Tran Thi B")
                .passwordHash(passwordEncoder.encode("Password123!"))
                .status("ACTIVE")
                .build();
        userRepository.save(user);

        LoginRequest loginReq = LoginRequest.builder()
                .phone(phone)
                .password("Password123!")
                .deviceId("device-test-02")
                .build();

        MvcResult loginResult = mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.accessToken", notNullValue()))
                .andExpect(jsonPath("$.data.refreshToken", notNullValue()))
                .andReturn();

        JsonNode loginNode = objectMapper.readTree(loginResult.getResponse().getContentAsString());
        String accessToken = loginNode.path("data").path("accessToken").asText();

        // Access protected resource /me
        mockMvc.perform(get("/me")
                        .header("Authorization", "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.phone", is(phone)))
                .andExpect(jsonPath("$.data.fullName", is("Tran Thi B")));
    }

    @Test
    @DisplayName("Flow 3: Account lockout after 5 consecutive failed logins (LOGIN_TEMP_LOCKED)")
    void testLoginLockout() throws Exception {
        String phone = "0987555666";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Le Van Lockout")
                .passwordHash(passwordEncoder.encode("CorrectPassword123!"))
                .status("ACTIVE")
                .failedLoginCount(0)
                .build();
        userRepository.save(user);

        LoginRequest wrongLoginReq = LoginRequest.builder()
                .phone(phone)
                .password("WrongPassword")
                .deviceId("device-lockout")
                .build();

        // 1st to 4th attempt: 401 UNAUTHORIZED
        for (int i = 1; i <= 4; i++) {
            mockMvc.perform(post("/auth/login")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(wrongLoginReq)))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.error.code", is(ErrorCode.INVALID_CREDENTIALS.name())));
        }

        // 5th attempt: triggers lockout -> 423 LOCKED
        mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(wrongLoginReq)))
                .andExpect(status().isLocked())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LOGIN_TEMP_LOCKED.name())));

        // 6th attempt (even with correct password) -> remains locked
        LoginRequest correctLoginReq = LoginRequest.builder()
                .phone(phone)
                .password("CorrectPassword123!")
                .deviceId("device-lockout")
                .build();

        mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(correctLoginReq)))
                .andExpect(status().isLocked())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LOGIN_TEMP_LOCKED.name())));
    }

    @Test
    @DisplayName("Flow 4: SYS-01 Step-Up Security (create challenge -> verify PIN -> single-use token -> reuse fails)")
    void testStepUpFlow() throws Exception {
        String phone = "0987777888";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Pham Step Up")
                .passwordHash(passwordEncoder.encode("Password123!"))
                .pinHash(passwordEncoder.encode("654321"))
                .status("ACTIVE")
                .build();
        user = userRepository.save(user);

        // 1. Create challenge for transaction
        ChallengeRequest chalReq = ChallengeRequest.builder()
                .userId(user.getId())
                .subjectType("TRANSACTION")
                .subjectId(UUID.randomUUID().toString())
                .purpose("TRANSFER_CONFIRM")
                .allowedMethods("PIN")
                .build();

        MvcResult chalResult = mockMvc.perform(post("/auth/challenges")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(chalReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.challengeId", notNullValue()))
                .andReturn();

        JsonNode chalNode = objectMapper.readTree(chalResult.getResponse().getContentAsString());
        UUID challengeId = UUID.fromString(chalNode.path("data").path("challengeId").asText());

        // 2. Verify challenge with PIN
        VerifyChallengeRequest verifyReq = VerifyChallengeRequest.builder()
                .method("PIN")
                .code("654321")
                .build();

        MvcResult verifyResult = mockMvc.perform(post("/auth/challenges/" + challengeId + "/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.authToken", notNullValue()))
                .andReturn();

        JsonNode verifyNode = objectMapper.readTree(verifyResult.getResponse().getContentAsString());
        String authToken = verifyNode.path("data").path("authToken").asText();

        // 3. Consume single-use authToken
        var consumed = stepUpService.consumeAuthToken(authToken, "TRANSFER_CONFIRM", chalReq.getSubjectId(), null);
        assertEquals("CONSUMED", consumed.getStatus());

        // 4. Reuse same authToken -> must fail with AUTH_TOKEN_USED
        var exception = assertThrows(com.wallet.common.exception.AppException.class, () ->
                stepUpService.consumeAuthToken(authToken, "TRANSFER_CONFIRM", chalReq.getSubjectId(), null));
        assertEquals(ErrorCode.AUTH_TOKEN_USED, exception.getErrorCode());
    }

    @Test
    @DisplayName("Flow 5: Password Reset Flow (Forgot -> Verify OTP -> Reset -> Old sessions revoked)")
    void testPasswordResetFlow() throws Exception {
        String phone = "0987999000";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Hoang Reset")
                .passwordHash(passwordEncoder.encode("OldPassword123!"))
                .status("ACTIVE")
                .build();
        userRepository.save(user);

        // 1. Initial Login
        LoginRequest loginReq = LoginRequest.builder()
                .phone(phone)
                .password("OldPassword123!")
                .deviceId("dev-reset")
                .build();

        MvcResult loginResult = mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginReq)))
                .andExpect(status().isOk())
                .andReturn();

        JsonNode loginNode = objectMapper.readTree(loginResult.getResponse().getContentAsString());
        String oldRefreshToken = loginNode.path("data").path("refreshToken").asText();

        // 2. Forgot password
        ForgotPasswordRequest forgotReq = ForgotPasswordRequest.builder().phone(phone).build();
        MvcResult forgotResult = mockMvc.perform(post("/auth/password/forgot")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(forgotReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.challengeId", notNullValue()))
                .andReturn();

        UUID challengeId = UUID.fromString(objectMapper.readTree(forgotResult.getResponse().getContentAsString())
                .path("data").path("challengeId").asText());

        // 3. Verify OTP
        String otp = OtpService.getLastGeneratedOtp();
        VerifyChallengeRequest verifyReq = VerifyChallengeRequest.builder()
                .method("OTP")
                .code(otp)
                .build();

        MvcResult verifyResult = mockMvc.perform(post("/auth/challenges/" + challengeId + "/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isOk())
                .andReturn();

        String authToken = objectMapper.readTree(verifyResult.getResponse().getContentAsString())
                .path("data").path("authToken").asText();

        // 4. Reset password
        ResetPasswordRequest resetReq = ResetPasswordRequest.builder()
                .phone(phone)
                .newPassword("NewBrandPassword123!")
                .build();

        mockMvc.perform(post("/auth/password/reset")
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(resetReq)))
                .andExpect(status().isOk());

        // 5. Old refresh token should be revoked
        RefreshTokenRequest refreshReq = RefreshTokenRequest.builder().refreshToken(oldRefreshToken).build();
        mockMvc.perform(post("/auth/token/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(refreshReq)))
                .andExpect(status().isUnauthorized());

        // 6. Old password fails, new password succeeds
        mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginReq)))
                .andExpect(status().isUnauthorized());

        LoginRequest newLoginReq = LoginRequest.builder()
                .phone(phone)
                .password("NewBrandPassword123!")
                .deviceId("dev-reset")
                .build();

        mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(newLoginReq)))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("Flow 6: Refresh token rotation and reuse detection")
    void testRefreshTokenRotationAndReuse() throws Exception {
        String phone = "0987000111";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Vu Rotation")
                .passwordHash(passwordEncoder.encode("Password123!"))
                .status("ACTIVE")
                .build();
        userRepository.save(user);

        // Login -> R1
        LoginRequest loginReq = LoginRequest.builder()
                .phone(phone)
                .password("Password123!")
                .deviceId("dev-rot")
                .build();

        MvcResult loginResult = mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginReq)))
                .andExpect(status().isOk())
                .andReturn();

        String r1 = objectMapper.readTree(loginResult.getResponse().getContentAsString())
                .path("data").path("refreshToken").asText();

        // Rotate R1 -> get R2
        RefreshTokenRequest refReq1 = RefreshTokenRequest.builder().refreshToken(r1).build();
        MvcResult refResult1 = mockMvc.perform(post("/auth/token/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(refReq1)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.refreshToken", notNullValue()))
                .andReturn();

        String r2 = objectMapper.readTree(refResult1.getResponse().getContentAsString())
                .path("data").path("refreshToken").asText();
        assertNotEquals(r1, r2);

        // Reuse R1 -> REUSE DETECTION: fails and revokes family!
        mockMvc.perform(post("/auth/token/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(refReq1)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.SESSION_EXPIRED.name())));

        // Now R2 should also be revoked because of reuse detection in family!
        RefreshTokenRequest refReq2 = RefreshTokenRequest.builder().refreshToken(r2).build();
        mockMvc.perform(post("/auth/token/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(refReq2)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.SESSION_EXPIRED.name())));
    }

    @Test
    @DisplayName("Reviewer Check 1: Register start rejects if there is an active PENDING_OTP registration request")
    void testActiveRegistrationConflict() throws Exception {
        String phone = "0987444555";
        RegisterStartRequest req = RegisterStartRequest.builder()
                .phone(phone)
                .fullName("Pending Test")
                .password("Password123!")
                .build();

        // 1st start -> OK
        mockMvc.perform(post("/auth/register/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk());

        // 2nd start while 1st is still PENDING_OTP -> 409 Conflict
        mockMvc.perform(post("/auth/register/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.PHONE_ALREADY_EXISTS.name())));
    }

    @Test
    @DisplayName("Reviewer Check 3: Change password rejects new password identical to current password")
    void testChangePasswordRejectsSamePassword() throws Exception {
        String phone = "0987666777";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .fullName("Pass Change Test")
                .passwordHash(passwordEncoder.encode("CurrentPass123!"))
                .status("ACTIVE")
                .build();
        user = userRepository.save(user);

        // Login to get token
        LoginRequest loginReq = LoginRequest.builder()
                .phone(phone)
                .password("CurrentPass123!")
                .build();

        MvcResult loginRes = mockMvc.perform(post("/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginReq)))
                .andExpect(status().isOk())
                .andReturn();

        String token = objectMapper.readTree(loginRes.getResponse().getContentAsString())
                .path("data").path("accessToken").asText();

        // Change password with same password -> 400 VALIDATION_ERROR
        ChangePasswordRequest changeReq = ChangePasswordRequest.builder()
                .currentPassword("CurrentPass123!")
                .newPassword("CurrentPass123!")
                .build();

        mockMvc.perform(post("/auth/password/change")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(changeReq)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.VALIDATION_ERROR.name())));
    }

    @Test
    @DisplayName("Reviewer Check 5: Email normalization to lowercase")
    void testEmailNormalization() throws Exception {
        String phone = "0987888999";
        userRepository.findByPhone(phone).ifPresent(userRepository::delete);

        RegisterStartRequest startReq = RegisterStartRequest.builder()
                .phone(phone)
                .fullName("Email Norm Test")
                .password("Password123!")
                .email("UPPER.CASE@DOMAIN.COM")
                .build();

        MvcResult startResult = mockMvc.perform(post("/auth/register/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(startReq)))
                .andExpect(status().isOk())
                .andReturn();

        UUID regId = UUID.fromString(objectMapper.readTree(startResult.getResponse().getContentAsString())
                .path("data").path("registrationId").asText());
        UUID chalId = UUID.fromString(objectMapper.readTree(startResult.getResponse().getContentAsString())
                .path("data").path("challengeId").asText());

        String otp = OtpService.getLastGeneratedOtp();
        VerifyChallengeRequest vReq = VerifyChallengeRequest.builder().method("OTP").code(otp).build();
        MvcResult vRes = mockMvc.perform(post("/auth/challenges/" + chalId + "/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(vReq)))
                .andExpect(status().isOk())
                .andReturn();

        String authToken = objectMapper.readTree(vRes.getResponse().getContentAsString())
                .path("data").path("authToken").asText();

        RegisterCompleteRequest cReq = RegisterCompleteRequest.builder()
                .registrationId(regId)
                .deviceId("dev-norm")
                .build();

        MvcResult cRes = mockMvc.perform(post("/auth/register/complete")
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(cReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.user.email", is("upper.case@domain.com")))
                .andReturn();

        // Verify stored in DB is normalized to lowercase
        User stored = userRepository.findByPhone(phone).orElseThrow();
        assertEquals("upper.case@domain.com", stored.getEmail());
    }
}
