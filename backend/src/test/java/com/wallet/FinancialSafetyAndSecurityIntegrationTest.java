package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.AuthChallenge;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bank.Bank;
import com.wallet.modules.bank.BankLink;
import com.wallet.modules.bank.BankLinkRepository;
import com.wallet.modules.bank.BankLinkStatus;
import com.wallet.modules.bank.BankRepository;
import com.wallet.modules.bnpl.*;
import com.wallet.modules.bnpl.dto.BnplQuoteRequest;
import com.wallet.modules.bnpl.dto.BnplRepaymentRequest;
import com.wallet.modules.groupfund.*;
import com.wallet.modules.groupfund.dto.ContributeFundRequest;
import com.wallet.modules.groupfund.dto.CreateGroupFundRequest;
import com.wallet.modules.groupfund.dto.WithdrawFundRequest;
import com.wallet.modules.transaction.TopupService;
import com.wallet.modules.transaction.TransferService;
import com.wallet.modules.transaction.dto.TopupRequest;
import com.wallet.modules.transaction.dto.TransferRequest;
import com.wallet.modules.transaction.dto.WithdrawalRequest;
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
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

import static org.hamcrest.Matchers.is;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * Extended P0 Integration Tests covering:
 * 1. Financial / Money Safety & Business Rules (BR-10, BR-28, BR-32, BR-35, Zero-Sum Ledger)
 * 2. Transaction States & Idempotency (PENDING timeout, Idempotency Conflict, Replay, Quote States)
 * 3. Concurrency & Race Conditions (Wallet Transfer, BNPL Transfer, Deadlock Prevention)
 * 4. Authorization, Step-Up Security & Cross-User IDOR Prevention
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class FinancialSafetyAndSecurityIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private UserRepository userRepository;
    @Autowired private WalletService walletService;
    @Autowired private AccountRepository accountRepository;
    @Autowired private TransactionRepository transactionRepository;
    @Autowired private LedgerEntryRepository ledgerEntryRepository;
    @Autowired private LedgerService ledgerService;
    @Autowired private BankRepository bankRepository;
    @Autowired private BankLinkRepository bankLinkRepository;
    @Autowired private StepUpService stepUpService;
    @Autowired private JwtTokenProvider jwtTokenProvider;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private TransferService transferService;
    @Autowired private BnplProfileRepository bnplProfileRepository;
    @Autowired private BnplDebtRepository bnplDebtRepository;
    @Autowired private BnplRepaymentQuoteRepository bnplRepaymentQuoteRepository;
    @Autowired private GroupMemberRepository groupMemberRepository;

    private User userA;
    private User userB;
    private User userC;
    private String jwtA;
    private String jwtB;
    private String jwtC;
    private BankLink bankLinkA;

    @BeforeEach
    void setUp() {
        userA = createUser("0931" + random6(), "USER ALPHA", "VERIFIED");
        userB = createUser("0932" + random6(), "USER BETA", "VERIFIED");
        userC = createUser("0933" + random6(), "USER GAMMA", "NONE");

        jwtA = jwtTokenProvider.generateToken(userA.getId(), userA.getPhone());
        jwtB = jwtTokenProvider.generateToken(userB.getId(), userB.getPhone());
        jwtC = jwtTokenProvider.generateToken(userC.getId(), userC.getPhone());

        walletService.createMainWallet(userA.getId());
        walletService.createMainWallet(userB.getId());
        walletService.createMainWallet(userC.getId());

        Bank bank = bankRepository.findAll().getFirst();
        bankLinkA = bankLinkRepository.save(BankLink.builder()
                .id(UUID.randomUUID())
                .userId(userA.getId())
                .bankId(bank.getId())
                .accountNumberHash("hash_" + UUID.randomUUID())
                .accountNumberMasked("****5678")
                .accountHolderName("USER ALPHA")
                .bankRef("MOCK-OK-" + UUID.randomUUID())
                .status(BankLinkStatus.ACTIVE)
                .build());
    }

    private String random6() {
        return String.valueOf(100000 + ThreadLocalRandom.current().nextInt(900000));
    }

    private User createUser(String phone, String fullName, String ekycStatus) {
        return userRepository.save(User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .email("sec_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName(fullName)
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .ekycStatus(ekycStatus)
                .build());
    }

    private String issueStepUpToken(User user, String purpose) {
        AuthChallenge challenge = stepUpService.createChallenge(
                user.getId(), purpose, user.getId().toString(), purpose, "PIN", null, user.getPhone()
        );
        return stepUpService.verifyChallenge(challenge.getId(), "PIN", "123456", null);
    }

    /**
     * Fund wallet via proper double-entry ledger posting so account balance always matches sum(ledger delta).
     */
    private UUID fundWalletViaLedger(User user, long amount) {
        Account wallet = walletService.getMainWallet(user.getId());
        Transaction txn = transactionRepository.save(Transaction.builder()
                .id(UUID.randomUUID())
                .code("SEED" + System.currentTimeMillis() + ThreadLocalRandom.current().nextInt(1000, 9999))
                .type(TransactionType.TOPUP)
                .status(TransactionStatus.SUCCESS)
                .amount(amount)
                .fee(0L)
                .initiatorUserId(user.getId())
                .completedAt(OffsetDateTime.now())
                .build());
        ledgerService.executePosting(txn, List.of(
                new PostEntry(TopupService.SYS_CASH_ACCOUNT_ID, LedgerDirection.DEBIT, amount, -amount),
                new PostEntry(wallet.getId(), LedgerDirection.CREDIT, amount, amount)
        ));
        return txn.getId();
    }

    // =========================================================================
    // 1. FINANCIAL & MONEY SAFETY TESTS
    // =========================================================================

    @Test
    @DisplayName("1.1 Chặn giao dịch số tiền <= 0 (0 và âm) trên Transfer, Topup, Withdrawal")
    void testRejectZeroAndNegativeAmounts() throws Exception {
        fundWalletViaLedger(userA, 1_000_000L);

        for (long invalidAmount : new long[]{0L, -50_000L}) {
            mockMvc.perform(post("/transfers")
                            .header("Authorization", "Bearer " + jwtA)
                            .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(
                                    TransferRequest.builder().recipientPhone(userB.getPhone()).amount(invalidAmount).build())))
                    .andExpect(status().is4xxClientError())
                    .andExpect(jsonPath("$.success", is(false)));

            mockMvc.perform(post("/topups")
                            .header("Authorization", "Bearer " + jwtA)
                            .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(
                                    TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(invalidAmount).build())))
                    .andExpect(status().is4xxClientError())
                    .andExpect(jsonPath("$.success", is(false)));

            mockMvc.perform(post("/withdrawals")
                            .header("Authorization", "Bearer " + jwtA)
                            .header("X-Auth-Token", issueStepUpToken(userA, "WITHDRAW"))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(
                                    WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(invalidAmount).build())))
                    .andExpect(status().is4xxClientError())
                    .andExpect(jsonPath("$.success", is(false)));
        }

        assertEquals(1_000_000L, walletService.getMainWallet(userA.getId()).getBalance());
        assertEquals(0L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    @Test
    @DisplayName("1.2 BR-10 BVA: Hạn mức Nạp & Rút qua HTTP API (20M/lần và 50M/ngày)")
    void testTopupAndWithdrawalLimitsEnforcedViaApi() throws Exception {
        // Topup > 20M/txn -> LIMIT_PER_TXN_EXCEEDED
        mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(20_000_001L).build())))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LIMIT_PER_TXN_EXCEEDED.name())));

        // Topup 20M + 20M + 10M = 50M (exact daily cap) -> all succeed
        for (long amt : new long[]{20_000_000L, 20_000_000L, 10_000_000L}) {
            mockMvc.perform(post("/topups")
                            .header("Authorization", "Bearer " + jwtA)
                            .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(
                                    TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(amt).build())))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.data.status", is("SUCCESS")));
        }

        // Topup +1 VND over 50M daily -> LIMIT_DAILY_EXCEEDED
        mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(1L).build())))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LIMIT_DAILY_EXCEEDED.name())));

        // Withdrawal > 20M/txn -> LIMIT_PER_TXN_EXCEEDED
        mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "WITHDRAW"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(20_000_001L).build())))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LIMIT_PER_TXN_EXCEEDED.name())));

        assertEquals(50_000_000L, walletService.getMainWallet(userA.getId()).getBalance());
    }

    @Test
    @DisplayName("1.3 BR-28: Chặn trả nợ BNPL một phần < 50.000 VND và chặn trả một phần khi đang có nợ quá hạn")
    void testBnplPartialRepaymentRules() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId())
                .creditLimit(2_000_000L)
                .availableLimit(1_500_000L)
                .status(BnplProfileStatus.ACTIVE)
                .billingDay(1)
                .dueDay(10)
                .build());

        BnplDebt activeDebt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userA.getId())
                .originalAmount(500_000L)
                .remainingAmount(500_000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("INTERNAL_TRANSFER")
                .dueDate(LocalDate.now().plusDays(15))
                .status(BnplDebtStatus.ACTIVE)
                .isOverdue(false)
                .build());

        // Partial < 50,000 VND -> 422 AMOUNT_INVALID
        mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.PARTIAL, 49_999L))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.AMOUNT_INVALID.name())));

        // Mark debt as OVERDUE -> Partial must be blocked with BNPL_PARTIAL_NOT_ALLOWED_AFTER_DUE
        activeDebt.setDueDate(LocalDate.now().minusDays(2));
        activeDebt.setStatus(BnplDebtStatus.OVERDUE);
        activeDebt.setOverdue(true);
        bnplDebtRepository.save(activeDebt);

        mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.PARTIAL, 100_000L))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_PARTIAL_NOT_ALLOWED_AFTER_DUE.name())));
    }

    @Test
    @DisplayName("1.4 BR-32: Trả nợ BNPL thất bại khi ví không đủ tiền -> không đổi dư nợ, hạn mức và số dư")
    void testBnplRepaymentInsufficientBalanceKeepsStateIntact() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId())
                .creditLimit(2_000_000L)
                .availableLimit(1_500_000L)
                .status(BnplProfileStatus.ACTIVE)
                .build());

        BnplDebt debt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userA.getId())
                .originalAmount(500_000L)
                .remainingAmount(500_000L)
                .feeAmount(0L)
                .feePaid(0L)
                .serviceCode("INTERNAL_TRANSFER")
                .dueDate(LocalDate.now().plusDays(10))
                .status(BnplDebtStatus.ACTIVE)
                .build());

        fundWalletViaLedger(userA, 200_000L); // < 500,000 debt

        String quoteRes = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.FULL, null))))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        UUID quoteId = UUID.fromString(objectMapper.readTree(quoteRes).path("data").path("quoteId").asText());

        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(quoteId, null))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.INSUFFICIENT_BALANCE.name())));

        // State must remain 100% unchanged
        assertEquals(200_000L, walletService.getMainWallet(userA.getId()).getBalance());
        assertEquals(500_000L, bnplDebtRepository.findById(debt.getId()).orElseThrow().getRemainingAmount());
        assertEquals(1_500_000L, bnplProfileRepository.findById(profile.getId()).orElseThrow().getAvailableLimit());
    }

    @Test
    @DisplayName("1.5 BR-35: Chặn chuyển khoản bằng nguồn BNPL khi hồ sơ đang bị khóa RESTRICTED")
    void testTransferWithRestrictedBnplProfileBlocked() throws Exception {
        bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId())
                .creditLimit(2_000_000L)
                .availableLimit(1_500_000L)
                .status(BnplProfileStatus.RESTRICTED)
                .restrictedSince(OffsetDateTime.now().minusDays(1))
                .build());

        TransferRequest req = new TransferRequest(userB.getPhone(), 200_000L, "Test restricted BNPL", null, "BNPL");
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_RESTRICTED_OVERDUE.name())));

        assertEquals(0L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    @Test
    @DisplayName("1.6 Zero-Sum Ledger: Chuỗi giao dịch hỗn hợp (Topup -> Transfer -> Withdraw -> BNPL Transfer -> Repay) cân bằng tuyệt đối")
    void testMultiOperationZeroSumLedgerIntegrity() throws Exception {
        List<UUID> txnIds = new ArrayList<>();

        // 1. Topup 2,000,000
        MvcResult topupRes = mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(2_000_000L).build())))
                .andExpect(status().isOk())
                .andReturn();
        txnIds.add(UUID.fromString(objectMapper.readTree(topupRes.getResponse().getContentAsString()).path("data").path("id").asText()));

        // 2. Transfer 500,000 A -> B
        MvcResult trfRes = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TransferRequest.builder().recipientPhone(userB.getPhone()).amount(500_000L).build())))
                .andExpect(status().isOk())
                .andReturn();
        txnIds.add(UUID.fromString(objectMapper.readTree(trfRes.getResponse().getContentAsString()).path("data").path("id").asText()));

        // 3. Withdraw 300,000 from A
        MvcResult wthRes = mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "WITHDRAW"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(300_000L).build())))
                .andExpect(status().isOk())
                .andReturn();
        txnIds.add(UUID.fromString(objectMapper.readTree(wthRes.getResponse().getContentAsString()).path("data").path("id").asText()));

        // 4. BNPL Transfer 400,000 A -> B
        bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId()).creditLimit(2_000_000L).availableLimit(2_000_000L)
                .status(BnplProfileStatus.ACTIVE).billingDay(1).dueDay(10).build());
        MvcResult bnplTrfRes = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new TransferRequest(userB.getPhone(), 400_000L, "BNPL transfer", null, "BNPL"))))
                .andExpect(status().isOk())
                .andReturn();
        txnIds.add(UUID.fromString(objectMapper.readTree(bnplTrfRes.getResponse().getContentAsString()).path("data").path("id").asText()));

        // 5. Repay BNPL 400,000 from A main wallet
        String quoteStr = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.FULL, null))))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        UUID quoteId = UUID.fromString(objectMapper.readTree(quoteStr).path("data").path("quoteId").asText());
        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(quoteId, null))))
                .andExpect(status().isOk());

        // Verify every transaction's ledger entries sum to 0
        for (UUID txnId : txnIds) {
            List<LedgerEntry> entries = ledgerEntryRepository.findByTransactionId(txnId);
            assertEquals(2, entries.size(), "Each transaction must have 2 double-entry rows");
            assertEquals(0L, entries.stream().mapToLong(LedgerEntry::getDelta).sum(), "Zero-sum violated for txn " + txnId);
        }

        // Verify exact balances: A = 2,000,000 - 500,000 - 300,000 - 400,000 = 800,000; B = 500,000 + 400,000 = 900,000
        assertEquals(800_000L, walletService.getMainWallet(userA.getId()).getBalance());
        assertEquals(900_000L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    // =========================================================================
    // 2. TRANSACTION STATES & IDEMPOTENCY TESTS
    // =========================================================================

    @Test
    @DisplayName("2.1 QT-GD-01.4: Topup Timeout (9.999.999 VND) -> PENDING, không cộng tiền sớm và không sinh bút toán")
    void testTopupTimeoutStaysPendingWithoutCrediting() throws Exception {
        MvcResult res = mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(9_999_999L).build())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status", is("PENDING")))
                .andReturn();

        UUID txnId = UUID.fromString(objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asText());
        assertEquals(0L, walletService.getMainWallet(userA.getId()).getBalance(), "Không được cộng tiền khi nạp đang PENDING");
        assertTrue(ledgerEntryRepository.findByTransactionId(txnId).isEmpty(), "Không được ghi bút toán khi chưa có kết quả cuối");
    }

    @Test
    @DisplayName("2.2 QT-GD-01.4: Withdrawal Timeout (9.999.999 VND) -> PENDING, giữ held_balance, không trừ balance")
    void testWithdrawalTimeoutKeepsHoldActive() throws Exception {
        fundWalletViaLedger(userA, 15_000_000L);

        MvcResult res = mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "WITHDRAW"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(9_999_999L).build())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status", is("PENDING")))
                .andReturn();

        UUID txnId = UUID.fromString(objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asText());
        Account walletAfter = walletService.getMainWallet(userA.getId());
        assertEquals(15_000_000L, walletAfter.getBalance(), "Balance chưa bị trừ vĩnh viễn khi rút đang PENDING");
        assertEquals(9_999_999L, walletAfter.getHeldBalance(), "Tiền phải được giữ trong held_balance");
        assertEquals(5_000_001L, walletAfter.getAvailableBalance(), "Số dư khả dụng giảm tương ứng phần đang hold");
        assertTrue(ledgerEntryRepository.findByTransactionId(txnId).isEmpty());
    }

    @Test
    @DisplayName("2.3 QT-GD-01.5: Idempotency Conflict khi gửi lại cùng key nhưng đổi số tiền -> 409 IDEMPOTENCY_CONFLICT")
    void testTransferIdempotencyConflictWithDifferentPayload() throws Exception {
        fundWalletViaLedger(userA, 2_000_000L);
        String idemKey = "IDEM-CONFLICT-" + UUID.randomUUID();

        // First call: 300,000 VND -> SUCCESS
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .header("Idempotency-Key", idemKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TransferRequest.builder().recipientPhone(userB.getPhone()).amount(300_000L).build())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status", is("SUCCESS")));

        // Second call: same key, different amount 500,000 -> 409 IDEMPOTENCY_CONFLICT
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .header("Idempotency-Key", idemKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TransferRequest.builder().recipientPhone(userB.getPhone()).amount(500_000L).build())))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.IDEMPOTENCY_CONFLICT.name())));

        assertEquals(1_700_000L, walletService.getMainWallet(userA.getId()).getBalance());
    }

    @Test
    @DisplayName("2.4 QT-GD-01.5: Idempotency Replay trên Topup và Withdrawal không cộng/trừ tiền 2 lần")
    void testTopupAndWithdrawalIdempotencyReplay() throws Exception {
        String topupKey = "IDEM-TOP-" + UUID.randomUUID();
        TopupRequest topupReq = TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(1_000_000L).build();

        MvcResult t1 = mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TOPUP"))
                        .header("Idempotency-Key", topupKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(topupReq)))
                .andExpect(status().isOk()).andReturn();
        MvcResult t2 = mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("Idempotency-Key", topupKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(topupReq)))
                .andExpect(status().isOk()).andReturn();

        assertEquals(
                objectMapper.readTree(t1.getResponse().getContentAsString()).path("data").path("code").asText(),
                objectMapper.readTree(t2.getResponse().getContentAsString()).path("data").path("code").asText()
        );
        assertEquals(1_000_000L, walletService.getMainWallet(userA.getId()).getBalance());

        // Withdrawal replay
        String withdrawKey = "IDEM-WTH-" + UUID.randomUUID();
        WithdrawalRequest wthReq = WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(400_000L).build();

        MvcResult w1 = mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "WITHDRAW"))
                        .header("Idempotency-Key", withdrawKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(wthReq)))
                .andExpect(status().isOk()).andReturn();
        MvcResult w2 = mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("Idempotency-Key", withdrawKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(wthReq)))
                .andExpect(status().isOk()).andReturn();

        assertEquals(
                objectMapper.readTree(w1.getResponse().getContentAsString()).path("data").path("code").asText(),
                objectMapper.readTree(w2.getResponse().getContentAsString()).path("data").path("code").asText()
        );
        assertEquals(600_000L, walletService.getMainWallet(userA.getId()).getBalance());
    }

    @Test
    @DisplayName("2.5 BNPL Quote State Machine: chặn dùng lại quote CONSUMED và quote EXPIRED")
    void testBnplQuoteConsumedAndExpiredRejected() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId()).creditLimit(2_000_000L).availableLimit(1_700_000L)
                .status(BnplProfileStatus.ACTIVE).build());

        bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId()).userId(userA.getId())
                .originalAmount(300_000L).remainingAmount(300_000L).feeAmount(0L).feePaid(0L)
                .serviceCode("INTERNAL_TRANSFER").dueDate(LocalDate.now().plusDays(15))
                .status(BnplDebtStatus.ACTIVE).build());

        fundWalletViaLedger(userA, 1_000_000L);

        // Quote 1: expire it manually -> BNPL_QUOTE_EXPIRED
        String q1Str = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.FULL, null))))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        UUID q1Id = UUID.fromString(objectMapper.readTree(q1Str).path("data").path("quoteId").asText());
        BnplRepaymentQuote q1 = bnplRepaymentQuoteRepository.findById(q1Id).orElseThrow();
        q1.setExpiresAt(OffsetDateTime.now().minusMinutes(1));
        bnplRepaymentQuoteRepository.save(q1);

        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(q1Id, null))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_QUOTE_EXPIRED.name())));

        // Quote 2: execute once -> OK; execute second time -> BNPL_QUOTE_CONSUMED
        String q2Str = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.FULL, null))))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        UUID q2Id = UUID.fromString(objectMapper.readTree(q2Str).path("data").path("quoteId").asText());

        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(q2Id, null))))
                .andExpect(status().isOk());

        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(q2Id, null))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BNPL_QUOTE_CONSUMED.name())));

        assertEquals(700_000L, walletService.getMainWallet(userA.getId()).getBalance());
    }

    // =========================================================================
    // 3. CONCURRENCY & RACE CONDITION TESTS
    // =========================================================================

    @Test
    @DisplayName("3.1 Concurrency: 2 lệnh chuyển ví 800k đồng thời trên số dư 1M -> đúng 1 SUCCESS, 1 INSUFFICIENT_BALANCE")
    void testConcurrentWalletTransfersPreventDoubleSpend() throws Exception {
        fundWalletViaLedger(userA, 1_000_000L);
        String token1 = issueStepUpToken(userA, "TRANSFER");
        String token2 = issueStepUpToken(userA, "TRANSFER");

        ExecutorService pool = Executors.newFixedThreadPool(2);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        AtomicInteger succeeded = new AtomicInteger(0);
        AtomicInteger insufficient = new AtomicInteger(0);
        AtomicInteger unexpected = new AtomicInteger(0);

        List<String> tokens = List.of(token1, token2);
        List<Future<?>> futures = new ArrayList<>();
        for (int i = 0; i < 2; i++) {
            final int idx = i;
            futures.add(pool.submit(() -> {
                ready.countDown();
                try {
                    start.await();
                    TransferRequest req = TransferRequest.builder()
                            .recipientPhone(userB.getPhone())
                            .amount(800_000L)
                            .note("Concurrent transfer " + idx)
                            .build();
                    transferService.transfer(userA.getId(), req, "CONCUR-TRF-" + idx + "-" + UUID.randomUUID(), tokens.get(idx));
                    succeeded.incrementAndGet();
                } catch (AppException e) {
                    if (e.getErrorCode() == ErrorCode.INSUFFICIENT_BALANCE) {
                        insufficient.incrementAndGet();
                    } else {
                        unexpected.incrementAndGet();
                    }
                } catch (Exception e) {
                    unexpected.incrementAndGet();
                }
            }));
        }

        assertTrue(ready.await(5, TimeUnit.SECONDS));
        start.countDown();
        for (Future<?> f : futures) {
            f.get(15, TimeUnit.SECONDS);
        }
        pool.shutdown();

        assertEquals(1, succeeded.get(), "Chỉ đúng 1 lệnh chuyển tiền được phép thành công");
        assertEquals(1, insufficient.get(), "Lệnh còn lại phải bị từ chối với INSUFFICIENT_BALANCE");
        assertEquals(0, unexpected.get(), "Không được xảy ra lỗi ngoài dự kiến");
        assertEquals(200_000L, walletService.getMainWallet(userA.getId()).getBalance());
        assertEquals(800_000L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    @Test
    @DisplayName("3.2 Concurrency: 2 lệnh chuyển nguồn BNPL 1.5M đồng thời trên hạn mức 2M -> đúng 1 SUCCESS, 1 BNPL_LIMIT_INSUFFICIENT")
    void testConcurrentBnplTransfersPreventOverLimit() throws Exception {
        bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId()).creditLimit(2_000_000L).availableLimit(2_000_000L)
                .status(BnplProfileStatus.ACTIVE).billingDay(1).dueDay(10).build());

        String token1 = issueStepUpToken(userA, "TRANSFER");
        String token2 = issueStepUpToken(userA, "TRANSFER");

        ExecutorService pool = Executors.newFixedThreadPool(2);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        AtomicInteger succeeded = new AtomicInteger(0);
        AtomicInteger limitFailed = new AtomicInteger(0);
        AtomicInteger unexpected = new AtomicInteger(0);

        List<String> tokens = List.of(token1, token2);
        List<Future<?>> futures = new ArrayList<>();
        for (int i = 0; i < 2; i++) {
            final int idx = i;
            futures.add(pool.submit(() -> {
                ready.countDown();
                try {
                    start.await();
                    TransferRequest req = new TransferRequest(userB.getPhone(), 1_500_000L, "Concurrent BNPL " + idx, null, "BNPL");
                    transferService.transfer(userA.getId(), req, "CONCUR-BNPL-" + idx + "-" + UUID.randomUUID(), tokens.get(idx));
                    succeeded.incrementAndGet();
                } catch (AppException e) {
                    if (e.getErrorCode() == ErrorCode.BNPL_LIMIT_INSUFFICIENT) {
                        limitFailed.incrementAndGet();
                    } else {
                        unexpected.incrementAndGet();
                    }
                } catch (Exception e) {
                    unexpected.incrementAndGet();
                }
            }));
        }

        assertTrue(ready.await(5, TimeUnit.SECONDS));
        start.countDown();
        for (Future<?> f : futures) {
            f.get(15, TimeUnit.SECONDS);
        }
        pool.shutdown();

        assertEquals(1, succeeded.get());
        assertEquals(1, limitFailed.get());
        assertEquals(0, unexpected.get());
        assertEquals(500_000L, bnplProfileRepository.findByUserId(userA.getId()).orElseThrow().getAvailableLimit());
        assertEquals(1, bnplDebtRepository.findByUserIdOrderByDueDateAsc(userA.getId()).size());
    }

    @Test
    @DisplayName("3.3 Deadlock Prevention: A -> B (300k) và B -> A (200k) bắn đồng thời không deadlock, bảo toàn tổng số dư")
    void testConcurrentBidirectionalTransfersNoDeadlock() throws Exception {
        fundWalletViaLedger(userA, 1_000_000L);
        fundWalletViaLedger(userB, 1_000_000L);

        String tokenA = issueStepUpToken(userA, "TRANSFER");
        String tokenB = issueStepUpToken(userB, "TRANSFER");

        ExecutorService pool = Executors.newFixedThreadPool(2);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        AtomicInteger succeeded = new AtomicInteger(0);
        List<Throwable> errors = new CopyOnWriteArrayList<>();

        Future<?> f1 = pool.submit(() -> {
            ready.countDown();
            try {
                start.await();
                transferService.transfer(userA.getId(),
                        TransferRequest.builder().recipientPhone(userB.getPhone()).amount(300_000L).build(),
                        "BIDIR-A-" + UUID.randomUUID(), tokenA);
                succeeded.incrementAndGet();
            } catch (Throwable t) {
                errors.add(t);
            }
        });

        Future<?> f2 = pool.submit(() -> {
            ready.countDown();
            try {
                start.await();
                transferService.transfer(userB.getId(),
                        TransferRequest.builder().recipientPhone(userA.getPhone()).amount(200_000L).build(),
                        "BIDIR-B-" + UUID.randomUUID(), tokenB);
                succeeded.incrementAndGet();
            } catch (Throwable t) {
                errors.add(t);
            }
        });

        assertTrue(ready.await(5, TimeUnit.SECONDS));
        start.countDown();
        f1.get(15, TimeUnit.SECONDS);
        f2.get(15, TimeUnit.SECONDS);
        pool.shutdown();

        assertTrue(errors.isEmpty(), "Không được có deadlock hoặc lỗi: " + errors);
        assertEquals(2, succeeded.get());
        assertEquals(900_000L, walletService.getMainWallet(userA.getId()).getBalance());
        assertEquals(1_100_000L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    // =========================================================================
    // 4. AUTHORIZATION, STEP-UP SECURITY & CROSS-USER IDOR TESTS
    // =========================================================================

    @Test
    @DisplayName("4.1 Unauthenticated & Tampered JWT bị chặn 401 trên mọi endpoint tài chính")
    void testUnauthenticatedAndTamperedJwtBlocked() throws Exception {
        String tamperedJwt = "Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJmYWtlIn0.invalid_signature";

        mockMvc.perform(post("/transfers").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/topups").header("Authorization", tamperedJwt).contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/withdrawals").header("Authorization", tamperedJwt).contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/bnpl/repayments").header("Authorization", tamperedJwt).contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/group-funds").header("Authorization", tamperedJwt))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("4.2 Step-Up Security: chặn chuyển tiền khi thiếu X-Auth-Token, sai purpose hoặc dùng token của user khác")
    void testStepUpTokenEnforcement() throws Exception {
        fundWalletViaLedger(userA, 1_000_000L);
        TransferRequest req = TransferRequest.builder().recipientPhone(userB.getPhone()).amount(100_000L).build();

        // Missing X-Auth-Token -> 403 AUTH_TOKEN_INVALID
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.AUTH_TOKEN_INVALID.name())));

        // Wrong purpose token (TOPUP token used for TRANSFER)
        String topupToken = issueStepUpToken(userA, "TOPUP");
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", topupToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.AUTH_TOKEN_INVALID.name())));

        // Another user's step-up token (User B's token used by User A)
        String userBToken = issueStepUpToken(userB, "TRANSFER");
        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", userBToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.AUTH_TOKEN_INVALID.name())));

        assertEquals(1_000_000L, walletService.getMainWallet(userA.getId()).getBalance());
    }

    @Test
    @DisplayName("4.3 IDOR BankLink: User B không thể nạp hoặc rút bằng bankLinkId của User A")
    void testCrossUserBankLinkIdorBlocked() throws Exception {
        fundWalletViaLedger(userB, 1_000_000L);

        mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + jwtB)
                        .header("X-Auth-Token", issueStepUpToken(userB, "TOPUP"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TopupRequest.builder().bankLinkId(bankLinkA.getId()).amount(200_000L).build())))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_LINK_NOT_FOUND.name())));

        mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + jwtB)
                        .header("X-Auth-Token", issueStepUpToken(userB, "WITHDRAW"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                WithdrawalRequest.builder().bankLinkId(bankLinkA.getId()).amount(200_000L).build())))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.BANK_LINK_NOT_FOUND.name())));

        assertEquals(1_000_000L, walletService.getMainWallet(userB.getId()).getBalance());
    }

    @Test
    @DisplayName("4.4 IDOR Transaction: Người thứ 3 (User C) bị chặn 403 khi tra cứu giao dịch giữa A và B")
    void testCrossUserTransactionQueryIdorBlocked() throws Exception {
        fundWalletViaLedger(userA, 500_000L);

        MvcResult trfRes = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + jwtA)
                        .header("X-Auth-Token", issueStepUpToken(userA, "TRANSFER"))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                TransferRequest.builder().recipientPhone(userB.getPhone()).amount(100_000L).build())))
                .andExpect(status().isOk())
                .andReturn();
        String txnCode = objectMapper.readTree(trfRes.getResponse().getContentAsString()).path("data").path("code").asText();

        // Sender A & Receiver B can view
        mockMvc.perform(get("/transactions/" + txnCode).header("Authorization", "Bearer " + jwtA))
                .andExpect(status().isOk());
        mockMvc.perform(get("/transactions/" + txnCode).header("Authorization", "Bearer " + jwtB))
                .andExpect(status().isOk());

        // Outsider C -> 403 FORBIDDEN
        mockMvc.perform(get("/transactions/" + txnCode).header("Authorization", "Bearer " + jwtC))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.FORBIDDEN.name())));
    }

    @Test
    @DisplayName("4.5 IDOR BNPL Quote: User B không thể thực thi quoteId trả nợ của User A")
    void testCrossUserBnplQuoteIdorBlocked() throws Exception {
        BnplProfile profile = bnplProfileRepository.save(BnplProfile.builder()
                .userId(userA.getId()).creditLimit(2_000_000L).availableLimit(1_500_000L)
                .status(BnplProfileStatus.ACTIVE).build());
        BnplDebt debt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId()).userId(userA.getId())
                .originalAmount(500_000L).remainingAmount(500_000L).feeAmount(0L).feePaid(0L)
                .serviceCode("INTERNAL_TRANSFER").dueDate(LocalDate.now().plusDays(10))
                .status(BnplDebtStatus.ACTIVE).build());
        fundWalletViaLedger(userB, 1_000_000L);

        String quoteStr = mockMvc.perform(post("/bnpl/repayments/quote")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplQuoteRequest(RepaymentMethod.FULL, null))))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        UUID quoteIdOfA = UUID.fromString(objectMapper.readTree(quoteStr).path("data").path("quoteId").asText());

        // User B attempts to execute User A's quote -> 404 NOT_FOUND
        mockMvc.perform(post("/bnpl/repayments")
                        .header("Authorization", "Bearer " + jwtB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new BnplRepaymentRequest(quoteIdOfA, null))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FOUND.name())));

        assertEquals(1_000_000L, walletService.getMainWallet(userB.getId()).getBalance());
        assertEquals(500_000L, bnplDebtRepository.findById(debt.getId()).orElseThrow().getRemainingAmount());
    }

    @Test
    @DisplayName("4.6 RBAC Quỹ nhóm (BR-21, BR-22, BR-23): Chặn Member rút/giải tán quỹ và chặn người ngoài góp/xem quỹ")
    void testGroupFundRoleAuthorizationEnforced() throws Exception {
        // User A creates group fund
        CreateGroupFundRequest createReq = new CreateGroupFundRequest(
                "Quỹ RBAC Test " + UUID.randomUUID().toString().substring(0, 6),
                "Mô tả", "Mục tiêu", 5_000_000L, null, 100_000L, 1_000_000L
        );
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + jwtA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).path("data").path("id").asText());

        // Add User B as MEMBER (User C is NOT a member)
        groupMemberRepository.save(GroupMember.builder()
                .id(UUID.randomUUID()).fundId(fundId).userId(userB.getId())
                .role(GroupRole.MEMBER).status(MemberStatus.ACTIVE).build());

        fundWalletViaLedger(userB, 1_000_000L);
        fundWalletViaLedger(userC, 1_000_000L);

        // User B contributes 200,000 -> OK
        mockMvc.perform(post("/group-funds/" + fundId + "/contribute")
                        .header("Authorization", "Bearer " + jwtB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new ContributeFundRequest(200_000L, "Member contribute"))))
                .andExpect(status().isOk());

        // Outsider User C tries to view detail & contribute -> 403 NOT_FUND_MEMBER
        mockMvc.perform(get("/group-funds/" + fundId).header("Authorization", "Bearer " + jwtC))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FUND_MEMBER.name())));
        mockMvc.perform(post("/group-funds/" + fundId + "/contribute")
                        .header("Authorization", "Bearer " + jwtC)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new ContributeFundRequest(100_000L, "Outsider"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FUND_MEMBER.name())));

        // Member User B tries to withdraw & dissolve -> 403 NOT_FUND_LEADER
        mockMvc.perform(post("/group-funds/" + fundId + "/withdraw")
                        .header("Authorization", "Bearer " + jwtB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new WithdrawFundRequest(100_000L, "Unauthorized withdraw"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FUND_LEADER.name())));
        mockMvc.perform(post("/group-funds/" + fundId + "/dissolve")
                        .header("Authorization", "Bearer " + jwtB))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FUND_LEADER.name())));

        // Outsider C balance unchanged
        assertEquals(1_000_000L, walletService.getMainWallet(userC.getId()).getBalance());
    }
}
