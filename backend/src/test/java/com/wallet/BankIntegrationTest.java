package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.AuthChallenge;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bank.*;
import com.wallet.modules.bank.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.Transaction;
import com.wallet.modules.wallet.TransactionRepository;
import com.wallet.modules.wallet.TransactionStatus;
import com.wallet.modules.wallet.TransactionType;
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

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class BankIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private BankRepository bankRepository;

    @Autowired
    private BankLinkRepository bankLinkRepository;

    @Autowired
    private BankLinkVerificationRepository bankLinkVerificationRepository;

    @Autowired
    private TransactionRepository transactionRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private StepUpService stepUpService;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private User testUser;
    private String jwtToken;

    @BeforeEach
    void setUp() {
        testUser = User.builder()
                .id(UUID.randomUUID())
                .phone("090" + (1000000 + (int)(Math.random() * 8999999)))
                .email("user_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("NGUYEN VAN A")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .build();
        testUser = userRepository.save(testUser);
        jwtToken = jwtTokenProvider.generateToken(testUser.getId(), testUser.getPhone());
    }

    @Test
    @DisplayName("1. GET /banks: trả về danh sách 5 ngân hàng được seed sẵn")
    void testGetBanksSeed() throws Exception {
        mockMvc.perform(get("/banks"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data", hasSize(greaterThanOrEqualTo(5))))
                .andExpect(jsonPath("$.data[0].code", is("VCB")))
                .andExpect(jsonPath("$.data[1].code", is("TCB")))
                .andExpect(jsonPath("$.data[2].code", is("MB")))
                .andExpect(jsonPath("$.data[3].code", is("VTB")))
                .andExpect(jsonPath("$.data[4].code", is("ACB")));
    }

    @Test
    @DisplayName("2. POST /bank-links/verify và POST /bank-links: luồng liên kết ngân hàng thành công")
    void testFullBankLinkFlow() throws Exception {
        VerifyBankLinkRequest verifyReq = VerifyBankLinkRequest.builder()
                .bankCode("VCB")
                .accountNumber("1234567890")
                .accountHolderName("NGUYEN VAN A")
                .build();

        MvcResult verifyRes = mockMvc.perform(post("/bank-links/verify")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.verificationId").isNotEmpty())
                .andExpect(jsonPath("$.data.challengeId").isNotEmpty())
                .andExpect(jsonPath("$.data.accountNumberMasked", is("****7890")))
                .andReturn();

        JsonNode verifyNode = objectMapper.readTree(verifyRes.getResponse().getContentAsString()).path("data");
        UUID verificationId = UUID.fromString(verifyNode.path("verificationId").asText());
        UUID challengeId = UUID.fromString(verifyNode.path("challengeId").asText());

        // Verify challenge using user's PIN "123456"
        String bindingHash = OtpService.sha256(verificationId.toString());
        String authToken = stepUpService.verifyChallenge(challengeId, "PIN", "123456", bindingHash);
        assertNotNull(authToken);

        // Complete bank link
        LinkBankRequest linkReq = LinkBankRequest.builder()
                .verificationId(verificationId)
                .build();

        MvcResult linkRes = mockMvc.perform(post("/bank-links")
                        .header("Authorization", "Bearer " + jwtToken)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(linkReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.bankCode", is("VCB")))
                .andExpect(jsonPath("$.data.status", is("ACTIVE")))
                .andExpect(jsonPath("$.data.accountNumberMasked", is("****7890")))
                .andReturn();

        JsonNode linkNode = objectMapper.readTree(linkRes.getResponse().getContentAsString()).path("data");
        UUID bankLinkId = UUID.fromString(linkNode.path("id").asText());

        // Verify Database state
        BankLink savedLink = bankLinkRepository.findById(bankLinkId).orElseThrow();
        assertEquals(BankLinkStatus.ACTIVE, savedLink.getStatus());
        assertEquals(testUser.getId(), savedLink.getUserId());
        assertNotNull(savedLink.getLinkedAt());

        BankLinkVerification verification = bankLinkVerificationRepository.findById(verificationId).orElseThrow();
        assertEquals(VerificationStatus.CONSUMED, verification.getStatus());
    }

    @Test
    @DisplayName("3. POST /bank-links/verify từ chối ngân hàng không hỗ trợ (BANK_UNSUPPORTED - 422)")
    void testVerifyBankUnsupported() throws Exception {
        VerifyBankLinkRequest verifyReq = VerifyBankLinkRequest.builder()
                .bankCode("NON_EXISTING_BANK")
                .accountNumber("1234567890")
                .accountHolderName("NGUYEN VAN A")
                .build();

        mockMvc.perform(post("/bank-links/verify")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_UNSUPPORTED.name())));
    }

    @Test
    @DisplayName("4. POST /bank-links/verify từ chối nếu số tài khoản đã có liên kết ACTIVE (BANK_LINK_ALREADY_EXISTS - 409)")
    void testVerifyBankAlreadyExists() throws Exception {
        Bank vcb = bankRepository.findByCode("VCB").orElseThrow();
        String accNum = "9876543210";
        String accHash = OtpService.sha256(accNum);

        // Pre-create an active link
        BankLink activeLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(vcb.getId())
                .accountNumberHash(accHash)
                .accountNumberMasked("****3210")
                .accountHolderName("NGUYEN VAN A")
                .bankRef("MOCK-REF-EXIST")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        bankLinkRepository.save(activeLink);

        VerifyBankLinkRequest verifyReq = VerifyBankLinkRequest.builder()
                .bankCode("VCB")
                .accountNumber(accNum)
                .accountHolderName("NGUYEN VAN A")
                .build();

        mockMvc.perform(post("/bank-links/verify")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(verifyReq)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_LINK_ALREADY_EXISTS.name())));
    }

    @Test
    @DisplayName("5. POST /bank-links từ chối nếu X-Auth-Token không hợp lệ hoặc đã dùng (403)")
    void testLinkBankInvalidToken() throws Exception {
        LinkBankRequest linkReq = LinkBankRequest.builder()
                .verificationId(UUID.randomUUID())
                .build();

        mockMvc.perform(post("/bank-links")
                        .header("Authorization", "Bearer " + jwtToken)
                        .header("X-Auth-Token", "invalid-token-12345")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(linkReq)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.AUTH_TOKEN_INVALID.name())));
    }

    @Test
    @DisplayName("6. POST /bank-links/{id}/unlink/check: canUnlink = false khi có giao dịch PENDING; true khi không có")
    void testCheckCanUnlink() throws Exception {
        Bank tcb = bankRepository.findByCode("TCB").orElseThrow();
        BankLink link = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(tcb.getId())
                .accountNumberHash(OtpService.sha256("55556666"))
                .accountNumberMasked("****6666")
                .accountHolderName("NGUYEN VAN A")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        link = bankLinkRepository.save(link);

        // Ban đầu chưa có txn nào -> canUnlink = true
        mockMvc.perform(post("/bank-links/" + link.getId() + "/unlink/check")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.canUnlink", is(true)));

        // Tạo giao dịch PENDING gắn với link này
        Transaction pendingTxn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TXN-PENDING-" + UUID.randomUUID().toString().substring(0, 8))
                .type(TransactionType.WITHDRAW)
                .status(TransactionStatus.PENDING)
                .amount(100_000L)
                .initiatorUserId(testUser.getId())
                .bankLinkId(link.getId())
                .pendingSince(OffsetDateTime.now())
                .build();
        transactionRepository.save(pendingTxn);

        // Sau khi có giao dịch PENDING -> canUnlink = false
        mockMvc.perform(post("/bank-links/" + link.getId() + "/unlink/check")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.canUnlink", is(false)))
                .andExpect(jsonPath("$.data.reason", containsString("chờ xử lý")));
    }

    @Test
    @DisplayName("7. POST /bank-links/{id}/unlink: từ chối với BANK_LINK_HAS_PENDING_TXN (409) khi có giao dịch PENDING")
    void testUnlinkBankWithPendingTxnRejected() throws Exception {
        Bank mb = bankRepository.findByCode("MB").orElseThrow();
        BankLink link = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(mb.getId())
                .accountNumberHash(OtpService.sha256("77778888"))
                .accountNumberMasked("****8888")
                .accountHolderName("NGUYEN VAN A")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        link = bankLinkRepository.save(link);

        // Tạo giao dịch PENDING
        Transaction pendingTxn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TXN-PENDING-UNLINK-" + UUID.randomUUID().toString().substring(0, 8))
                .type(TransactionType.TOPUP)
                .status(TransactionStatus.PENDING)
                .amount(200_000L)
                .initiatorUserId(testUser.getId())
                .bankLinkId(link.getId())
                .pendingSince(OffsetDateTime.now())
                .build();
        transactionRepository.save(pendingTxn);

        // Thử hủy liên kết khi còn giao dịch PENDING
        mockMvc.perform(post("/bank-links/" + link.getId() + "/unlink")
                        .header("Authorization", "Bearer " + jwtToken)
                        .header("X-Auth-Token", "mock-token"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_LINK_HAS_PENDING_TXN.name())));
    }

    @Test
    @DisplayName("8. POST /bank-links/{id}/unlink: hủy thành công với X-Auth-Token khi không còn giao dịch pending")
    void testUnlinkBankSuccess() throws Exception {
        Bank acb = bankRepository.findByCode("ACB").orElseThrow();
        BankLink link = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(acb.getId())
                .accountNumberHash(OtpService.sha256("11223344"))
                .accountNumberMasked("****3344")
                .accountHolderName("NGUYEN VAN A")
                .bankRef("MOCK-REF-ACB")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        link = bankLinkRepository.save(link);

        // Tạo challenge UNLINK_BANK
        String bindingHash = OtpService.sha256(link.getId().toString());
        AuthChallenge challenge = stepUpService.createChallenge(
                testUser.getId(),
                "BANK_LINK",
                link.getId().toString(),
                "UNLINK_BANK",
                "PIN,OTP",
                bindingHash,
                testUser.getPhone()
        );

        // Xác thực PIN
        String authToken = stepUpService.verifyChallenge(challenge.getId(), "PIN", "123456", bindingHash);
        assertNotNull(authToken);

        // Gọi hủy liên kết
        mockMvc.perform(post("/bank-links/" + link.getId() + "/unlink")
                        .header("Authorization", "Bearer " + jwtToken)
                        .header("X-Auth-Token", authToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("UNLINKED")));

        // Kiểm tra Database
        BankLink updated = bankLinkRepository.findById(link.getId()).orElseThrow();
        assertEquals(BankLinkStatus.UNLINKED, updated.getStatus());
        assertNotNull(updated.getUnlinkedAt());
    }

    @Test
    @DisplayName("9. POST /bank-links/{id}/unlink: từ chối 404 nếu liên kết không thuộc người dùng")
    void testUnlinkOtherUserBankLink() throws Exception {
        // Tạo User khác sở hữu bank link
        User otherUser = User.builder()
                .id(UUID.randomUUID())
                .phone("0987654321")
                .email("other@test.vn")
                .fullName("OTHER USER")
                .passwordHash("hash")
                .status("ACTIVE")
                .build();
        otherUser = userRepository.save(otherUser);

        Bank vtb = bankRepository.findByCode("VTB").orElseThrow();
        BankLink otherLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(otherUser.getId())
                .bankId(vtb.getId())
                .accountNumberHash(OtpService.sha256("99887766"))
                .accountNumberMasked("****7766")
                .accountHolderName("OTHER USER")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        otherLink = bankLinkRepository.save(otherLink);

        // testUser gọi hủy link của otherUser
        mockMvc.perform(post("/bank-links/" + otherLink.getId() + "/unlink")
                        .header("Authorization", "Bearer " + jwtToken)
                        .header("X-Auth-Token", "dummy-token"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_LINK_NOT_FOUND.name())));
    }

    @Test
    @DisplayName("10. GET /bank-links: chỉ trả về các liên kết ACTIVE của người dùng")
    void testGetActiveBankLinksOnly() throws Exception {
        Bank vcb = bankRepository.findByCode("VCB").orElseThrow();
        Bank tcb = bankRepository.findByCode("TCB").orElseThrow();

        // 1 active link
        BankLink activeLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(vcb.getId())
                .accountNumberHash(OtpService.sha256("10101010"))
                .accountNumberMasked("****1010")
                .accountHolderName("NGUYEN VAN A")
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        bankLinkRepository.save(activeLink);

        // 1 unlinked link
        BankLink unlinkedLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(testUser.getId())
                .bankId(tcb.getId())
                .accountNumberHash(OtpService.sha256("20202020"))
                .accountNumberMasked("****2020")
                .accountHolderName("NGUYEN VAN A")
                .status(BankLinkStatus.UNLINKED)
                .linkedAt(OffsetDateTime.now().minusDays(1))
                .unlinkedAt(OffsetDateTime.now())
                .build();
        bankLinkRepository.save(unlinkedLink);

        mockMvc.perform(get("/bank-links")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].bankCode", is("VCB")))
                .andExpect(jsonPath("$.data[0].status", is("ACTIVE")));
    }
}
