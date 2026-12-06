package com.wallet;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bnpl.*;
import com.wallet.modules.bnpl.dto.*;
import com.wallet.modules.transaction.dto.TransferRequest;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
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

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class BnplIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private WalletService walletService;

    @Autowired
    private AccountRepository accountRepository;

    @Autowired
    private BnplProfileRepository bnplProfileRepository;

    @Autowired
    private StepUpService stepUpService;

    @Autowired
    private BnplDebtRepository bnplDebtRepository;

    @Autowired
    private BnplRepaymentQuoteRepository bnplRepaymentQuoteRepository;

    @Autowired
    private BnplRepaymentRepository bnplRepaymentRepository;

    @Autowired
    private BnplRepaymentAllocationRepository bnplRepaymentAllocationRepository;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private User verifiedUser;
    private String verifiedJwt;

    private User unverifiedUser;
    private String unverifiedJwt;

    @BeforeEach
    void setUp() {
        // Create verified user
        verifiedUser = User.builder()
                .id(UUID.randomUUID())
                .phone("097" + (1000000 + (int)(Math.random() * 8999999)))
                .email("bnpl_ver_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("NGUYEN VAN VERIFIED")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .ekycStatus("VERIFIED")
                .build();
        verifiedUser = userRepository.save(verifiedUser);
        verifiedJwt = jwtTokenProvider.generateToken(verifiedUser.getId(), verifiedUser.getPhone());
        walletService.createMainWallet(verifiedUser.getId());

        // Create unverified user
        unverifiedUser = User.builder()
                .id(UUID.randomUUID())
                .phone("096" + (1000000 + (int)(Math.random() * 8999999)))
                .email("bnpl_unver_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("NGUYEN VAN UNVERIFIED")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .ekycStatus("NONE")
                .build();
        unverifiedUser = userRepository.save(unverifiedUser);
        unverifiedJwt = jwtTokenProvider.generateToken(unverifiedUser.getId(), unverifiedUser.getPhone());
        walletService.createMainWallet(unverifiedUser.getId());
    }

    private void topupUserWallet(UUID userId, long amount) {
        Account wallet = walletService.getMainWallet(userId);
        wallet.setBalance(wallet.getBalance() + amount);
        accountRepository.save(wallet);
    }

    @Test
    @DisplayName("1. Đăng ký thành công nhận 2.000.000 VND hạn mức khi ekycStatus == VERIFIED")
    void testRegisterBnpl_Success_WhenEkycVerified() throws Exception {
        BnplRegisterRequest req = new BnplRegisterRequest("1.0");

        mockMvc.perform(post("/bnpl/register")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.creditLimit", is(2000000)))
                .andExpect(jsonPath("$.data.availableLimit", is(2000000)))
                .andExpect(jsonPath("$.data.usedLimit", is(0)))
                .andExpect(jsonPath("$.data.status", is("ACTIVE")))
                .andExpect(jsonPath("$.data.billingDay", is(1)))
                .andExpect(jsonPath("$.data.dueDay", is(10)));

        BnplProfile profile = bnplProfileRepository.findByUserId(verifiedUser.getId()).orElse(null);
        assertNotNull(profile);
        assertEquals(2000000L, profile.getCreditLimit());
        assertEquals(2000000L, profile.getAvailableLimit());
        assertEquals(BnplProfileStatus.ACTIVE, profile.getStatus());
    }

    @Test
    @DisplayName("2. Từ chối 403 EKYC_REQUIRED khi chưa eKYC")
    void testRegisterBnpl_Forbidden_WhenEkycNotVerified() throws Exception {
        BnplRegisterRequest req = new BnplRegisterRequest("1.0");

        mockMvc.perform(post("/bnpl/register")
                        .header("Authorization", "Bearer " + unverifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.EKYC_REQUIRED.name())));
    }

    @Test
    @DisplayName("3. Từ chối 409 BNPL_ALREADY_REGISTERED khi đã có hồ sơ")
    void testRegisterBnpl_Conflict_WhenAlreadyRegistered() throws Exception {
        // First registration
        BnplRegisterRequest req = new BnplRegisterRequest("1.0");
        mockMvc.perform(post("/bnpl/register")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk());

        // Second registration attempt
        mockMvc.perform(post("/bnpl/register")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_ALREADY_REGISTERED.name())));
    }

    private String createVerifiedTransferAuthToken(UUID userId) {
        var challenge = stepUpService.createChallenge(userId, "TRANSFER", userId.toString(), "TRANSFER", "PIN", null, null);
        return stepUpService.verifyChallenge(challenge.getId(), "PIN", "123456", null);
    }

    @Test
    @DisplayName("4. Chuyển khoản ví nội bộ bằng BNPL thành công, giảm hạn mức, tạo khoản nợ, ledger cân bằng")
    void testTransferWithBnpl_Success_DeductsLimitCreatesDebtAndBalancesLedger() throws Exception {
        bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(2000000L)
                .status(BnplProfileStatus.ACTIVE)
                .billingDay(1)
                .dueDay(10)
                .build());

        Account senderWalletBefore = walletService.getMainWallet(verifiedUser.getId());
        Account receiverWalletBefore = walletService.getMainWallet(unverifiedUser.getId());
        Account sysBnplBefore = accountRepository.findById(BnplService.SYS_BNPL_ACCOUNT_ID).orElseThrow();

        String authToken = createVerifiedTransferAuthToken(verifiedUser.getId());
        TransferRequest req = new TransferRequest(unverifiedUser.getPhone(), 500000L, "Chuyển tiền BNPL", null, "BNPL");

        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.amount", is(500000)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")));

        BnplProfile profile = bnplProfileRepository.findByUserId(verifiedUser.getId()).orElseThrow();
        assertEquals(1500000L, profile.getAvailableLimit());

        List<BnplDebt> debts = bnplDebtRepository.findByUserIdOrderByDueDateAsc(verifiedUser.getId());
        assertEquals(1, debts.size());
        assertEquals("INTERNAL_TRANSFER", debts.get(0).getServiceCode());
        assertEquals(500000L, debts.get(0).getRemainingAmount());
        assertEquals(BnplDebtStatus.ACTIVE, debts.get(0).getStatus());

        Account senderWalletAfter = walletService.getMainWallet(verifiedUser.getId());
        Account receiverWalletAfter = walletService.getMainWallet(unverifiedUser.getId());
        Account sysBnplAfter = accountRepository.findById(BnplService.SYS_BNPL_ACCOUNT_ID).orElseThrow();
        assertEquals(0L, senderWalletAfter.getBalance() - senderWalletBefore.getBalance());
        assertEquals(500000L, receiverWalletAfter.getBalance() - receiverWalletBefore.getBalance());
        assertEquals(-500000L, sysBnplAfter.getBalance() - sysBnplBefore.getBalance());
    }

    @Test
    @DisplayName("5. Chuyển khoản bằng BNPL vượt quá hạn mức khả dụng -> 422 BNPL_LIMIT_INSUFFICIENT")
    void testTransferWithBnpl_InsufficientLimit_Fails() throws Exception {
        bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(2000000L)
                .status(BnplProfileStatus.ACTIVE)
                .billingDay(1)
                .dueDay(10)
                .build());

        String authToken = createVerifiedTransferAuthToken(verifiedUser.getId());
        TransferRequest req = new TransferRequest(unverifiedUser.getPhone(), 2500000L, "Quá hạn mức", null, "BNPL");

        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_LIMIT_INSUFFICIENT.name())));
    }

    @Test
    @DisplayName("6. Tạo báo giá trả nợ thành công, hash SHA-256 nhất quán")
    void testRepaymentQuote_GeneratesConsistentDebtsHash() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(1500000L)
                .status(BnplProfileStatus.ACTIVE)
                .build());

        BnplDebt debt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(verifiedUser.getId())
                .originalAmount(500000L)
                .remainingAmount(500000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("PHONE_TOPUP")
                .dueDate(LocalDate.now().plusDays(20))
                .status(BnplDebtStatus.ACTIVE)
                .build());

        BnplQuoteRequest req = new BnplQuoteRequest(RepaymentMethod.FULL, null);

        String expectedHash = BnplService.calculateDebtsHash(List.of(debt));

        mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.method", is("FULL")))
                .andExpect(jsonPath("$.data.actualAmount", is(500000)))
                .andExpect(jsonPath("$.data.debtsHash", is(expectedHash)))
                .andExpect(jsonPath("$.data.allocations", hasSize(1)));
    }

    @Test
    @DisplayName("7. Thanh toán nợ theo đúng thứ tự Thác nước (phí trước, gốc quá hạn cũ nhất trước, gốc trong hạn)")
    void testRepaymentExecute_WaterfallAllocation() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(1500000L)
                .status(BnplProfileStatus.ACTIVE)
                .build());

        // Overdue Debt: principal 200k, fee 20k
        BnplDebt debtOverdue = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(verifiedUser.getId())
                .originalAmount(200000L)
                .remainingAmount(200000L)
                .feeAmount(20000L)
                .feePaid(0L)
                .serviceCode("PHONE_TOPUP")
                .dueDate(LocalDate.now().minusDays(5))
                .status(BnplDebtStatus.OVERDUE)
                .isOverdue(true)
                .build());

        // Normal Active Debt: principal 300k, fee 0
        BnplDebt debtNormal = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(verifiedUser.getId())
                .originalAmount(300000L)
                .remainingAmount(300000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("EVN_ELECTRICITY")
                .dueDate(LocalDate.now().plusDays(25))
                .status(BnplDebtStatus.ACTIVE)
                .isOverdue(false)
                .build());

        // Top up user's wallet
        topupUserWallet(verifiedUser.getId(), 1000000L);

        // Create quote
        BnplQuoteRequest quoteReq = new BnplQuoteRequest(RepaymentMethod.FULL, null);
        String quoteResStr = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(quoteReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.actualAmount", is(520000))) // 200k + 20k + 300k
                .andReturn().getResponse().getContentAsString();

        UUID quoteId = UUID.fromString(objectMapper.readTree(quoteResStr).path("data").path("quoteId").asText());

        // Execute repayment
        BnplRepaymentRequest repayReq = new BnplRepaymentRequest(quoteId, null);
        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(repayReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.amount", is(520000)))
                .andExpect(jsonPath("$.data.allocations", hasSize(2)));

        // Verify debts updated
        BnplDebt updatedOverdue = bnplDebtRepository.findById(debtOverdue.getId()).orElseThrow();
        assertEquals(0L, updatedOverdue.getRemainingAmount());
        assertEquals(20000L, updatedOverdue.getFeePaid());
        assertEquals(BnplDebtStatus.PAID, updatedOverdue.getStatus());

        BnplDebt updatedNormal = bnplDebtRepository.findById(debtNormal.getId()).orElseThrow();
        assertEquals(0L, updatedNormal.getRemainingAmount());
        assertEquals(BnplDebtStatus.PAID, updatedNormal.getStatus());
    }

    @Test
    @DisplayName("8. Khi nợ thay đổi trong khi quote đang mở, trả về 409 BNPL_AMOUNT_CHANGED")
    void testRepaymentExecute_AmountChanged_Returns409() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(1700000L)
                .status(BnplProfileStatus.ACTIVE)
                .build());

        BnplDebt debt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(verifiedUser.getId())
                .originalAmount(300000L)
                .remainingAmount(300000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("PHONE_TOPUP")
                .dueDate(LocalDate.now().plusDays(10))
                .status(BnplDebtStatus.ACTIVE)
                .build());

        topupUserWallet(verifiedUser.getId(), 1000000L);

        // Create quote
        BnplQuoteRequest quoteReq = new BnplQuoteRequest(RepaymentMethod.FULL, null);
        String quoteResStr = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(quoteReq)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        UUID quoteId = UUID.fromString(objectMapper.readTree(quoteResStr).path("data").path("quoteId").asText());

        // Modify debt balance before executing repayment
        debt.setRemainingAmount(200000L);
        bnplDebtRepository.save(debt);

        // Execute repayment -> Should fail with 409 BNPL_AMOUNT_CHANGED
        BnplRepaymentRequest repayReq = new BnplRepaymentRequest(quoteId, null);
        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(repayReq)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_AMOUNT_CHANGED.name())));
    }

    @Test
    @DisplayName("9. Khôi phục hạn mức khả dụng và tự động mở khóa từ RESTRICTED về ACTIVE")
    void testRepaymentExecute_RestoresAvailableLimit_AndUnlocksProfile() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(verifiedUser.getId())
                .creditLimit(2000000L)
                .availableLimit(1500000L)
                .status(BnplProfileStatus.RESTRICTED)
                .restrictedSince(OffsetDateTime.now().minusDays(3))
                .build());

        BnplDebt overdueDebt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(verifiedUser.getId())
                .originalAmount(500000L)
                .remainingAmount(500000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("PHONE_TOPUP")
                .dueDate(LocalDate.now().minusDays(5))
                .status(BnplDebtStatus.OVERDUE)
                .isOverdue(true)
                .build());

        topupUserWallet(verifiedUser.getId(), 1000000L);

        // Create quote
        BnplQuoteRequest quoteReq = new BnplQuoteRequest(RepaymentMethod.FULL, null);
        String quoteResStr = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(quoteReq)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        UUID quoteId = UUID.fromString(objectMapper.readTree(quoteResStr).path("data").path("quoteId").asText());

        // Execute repayment
        BnplRepaymentRequest repayReq = new BnplRepaymentRequest(quoteId, null);
        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + verifiedJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(repayReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.restoredAvailableLimit", is(2000000)))
                .andExpect(jsonPath("$.data.profileStatus", is("ACTIVE")));

        // Verify profile in DB is unlocked
        BnplProfile updatedProfile = bnplProfileRepository.findById(profile.getId()).orElseThrow();
        assertEquals(BnplProfileStatus.ACTIVE, updatedProfile.getStatus());
        assertNull(updatedProfile.getRestrictedSince());
        assertEquals(2000000L, updatedProfile.getAvailableLimit());
    }
}
