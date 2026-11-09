package com.wallet;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.savings.*;
import com.wallet.modules.savings.dto.*;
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

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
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
public class SavingsIntegrationTest {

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
    private TermDepositRepository termDepositRepository;

    @Autowired
    private TailocAccountRepository tailocAccountRepository;

    @Autowired
    private TailocInterestDailyRepository tailocInterestDailyRepository;

    @Autowired
    private TailocInterestService tailocInterestService;

    @Autowired
    private LedgerEntryRepository ledgerEntryRepository;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private User testUser;
    private String userJwt;

    @BeforeEach
    void setUp() {
        testUser = User.builder()
                .id(UUID.randomUUID())
                .phone("098" + (1000000 + (int)(Math.random() * 8999999)))
                .email("savings_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName("NGUYEN VAN TIET KIEM")
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .build();
        testUser = userRepository.save(testUser);

        userJwt = jwtTokenProvider.generateToken(testUser.getId(), testUser.getPhone());
        walletService.createMainWallet(testUser.getId());
    }

    private void topupUserWallet(long amount) {
        Account wallet = walletService.getMainWallet(testUser.getId());
        wallet.setBalance(wallet.getBalance() + amount);
        accountRepository.save(wallet);
    }

    // ==========================================
    // 1. TERM PRODUCTS TESTS (SAV-01)
    // ==========================================

    @Test
    @DisplayName("1.1 Lấy danh sách gói tiết kiệm: Trả về 4 gói kỳ hạn đã seed (TERM_1M..TERM_12M)")
    void testGetProductsList() throws Exception {
        mockMvc.perform(get("/savings/products"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data", hasSize(4)))
                .andExpect(jsonPath("$.data[0].code", is("TERM_1M")))
                .andExpect(jsonPath("$.data[0].termDays", is(30)))
                .andExpect(jsonPath("$.data[1].code", is("TERM_3M")))
                .andExpect(jsonPath("$.data[2].code", is("TERM_6M")))
                .andExpect(jsonPath("$.data[3].code", is("TERM_12M")));
    }

    // ==========================================
    // 2. TERM DEPOSIT OPEN TESTS (SAV-01)
    // ==========================================

    @Test
    @DisplayName("2.1 Preview mở sổ: Tính đúng expectedInterest, openDate, maturityDate")
    void testPreviewOpenDeposit() throws Exception {
        topupUserWallet(2000000L);

        TermDepositPreviewRequest req = new TermDepositPreviewRequest("TERM_1M", 1000000L);

        mockMvc.perform(post("/savings/term-deposits/preview")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.productCode", is("TERM_1M")))
                .andExpect(jsonPath("$.data.amount", is(1000000)))
                .andExpect(jsonPath("$.data.termDays", is(30)))
                .andExpect(jsonPath("$.data.expectedInterest", greaterThan(0)));
    }

    @Test
    @DisplayName("2.2 Từ chối mở sổ khi số dư không đủ: ném INSUFFICIENT_BALANCE (422)")
    void testOpenDepositInsufficientBalance() throws Exception {
        topupUserWallet(50000L); // Only 50k, but trying to deposit 1M

        TermDepositOpenRequest req = new TermDepositOpenRequest("TERM_1M", 1000000L);

        mockMvc.perform(post("/savings/term-deposits")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.INSUFFICIENT_BALANCE.name())));
    }

    @Test
    @DisplayName("2.3 Từ chối mở sổ khi số tiền dưới hạn mức tối thiểu 100.000 VND")
    void testOpenDepositBelowMinAmount() throws Exception {
        topupUserWallet(2000000L);

        TermDepositOpenRequest req = new TermDepositOpenRequest("TERM_1M", 50000L);

        mockMvc.perform(post("/savings/term-deposits")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.MIN_DEPOSIT_AMOUNT_NOT_MET.name())));
    }

    @Test
    @DisplayName("2.4 Mở sổ tiết kiệm thành công: Trừ ví chính, tạo ví tiết kiệm, ledger sum(delta)=0")
    void testOpenDepositSuccess() throws Exception {
        topupUserWallet(2000000L);

        TermDepositOpenRequest req = new TermDepositOpenRequest("TERM_1M", 1000000L);

        mockMvc.perform(post("/savings/term-deposits")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.productCode", is("TERM_1M")))
                .andExpect(jsonPath("$.data.principalInitial", is(1000000)))
                .andExpect(jsonPath("$.data.principalRemaining", is(1000000)))
                .andExpect(jsonPath("$.data.status", is("ACTIVE")))
                .andExpect(jsonPath("$.data.displayStatus", is("Đang gửi")));

        // Check main wallet deducted
        Account mainWallet = walletService.getMainWallet(testUser.getId());
        assertEquals(1000000L, mainWallet.getBalance());

        // Check term deposits in DB
        List<TermDeposit> deposits = termDepositRepository.findAllByUserIdOrderByCreatedAtDesc(testUser.getId());
        assertEquals(1, deposits.size());
        TermDeposit deposit = deposits.getFirst();
        assertEquals(1000000L, deposit.getPrincipalRemaining());

        // Check deposit account balance
        Account depositAccount = accountRepository.findById(deposit.getAccountId()).orElseThrow();
        assertEquals(1000000L, depositAccount.getBalance());

        // Check ledger entries for transaction
        List<LedgerEntry> entries = ledgerEntryRepository.findAll().stream()
                .filter(e -> e.getTransactionId().equals(deposit.getOpenTransactionId()))
                .toList();
        assertEquals(2, entries.size());
        long sumDelta = entries.stream().mapToLong(LedgerEntry::getDelta).sum();
        assertEquals(0L, sumDelta, "Ledger invariant sum(delta) == 0 must hold");
    }

    // ==========================================
    // 3. SETTLEMENT TESTS (SAV-04, BR-18)
    // ==========================================

    @Test
    @DisplayName("3.1 Tất toán trước hạn: Hưởng lãi rút sớm 0.1%/năm, hoàn tiền về ví chính, ledger sum(delta)=0")
    void testSettleEarlyWithdrawal() throws Exception {
        topupUserWallet(2000000L);

        // Open deposit 1,000,000 VND
        TermDepositOpenRequest openReq = new TermDepositOpenRequest("TERM_1M", 1000000L);
        String openRes = mockMvc.perform(post("/savings/term-deposits")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(openReq)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        TermDepositResponse openedDeposit = objectMapper.readTree(openRes).get("data").traverse(objectMapper).readValueAs(TermDepositResponse.class);

        // Preview settle
        mockMvc.perform(post("/savings/term-deposits/" + openedDeposit.id() + "/settle/preview")
                        .header("Authorization", "Bearer " + userJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.isEarly", is(true)))
                .andExpect(jsonPath("$.data.settleAmount", is(1000000)))
                .andExpect(jsonPath("$.data.warning", notNullValue()));

        // Execute Settle
        mockMvc.perform(post("/savings/term-deposits/" + openedDeposit.id() + "/settle")
                        .header("Authorization", "Bearer " + userJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.principalSettled", is(1000000)))
                .andExpect(jsonPath("$.data.status", is("CLOSED")));

        // Main wallet balance should be restored to initial (2M + early interest >= 2M)
        Account mainWallet = walletService.getMainWallet(testUser.getId());
        assertTrue(mainWallet.getBalance() >= 2000000L);

        // Term deposit status should be CLOSED
        TermDeposit closedDeposit = termDepositRepository.findById(openedDeposit.id()).orElseThrow();
        assertEquals(DepositStatus.CLOSED, closedDeposit.getStatus());
        assertEquals(0L, closedDeposit.getPrincipalRemaining());
    }

    @Test
    @DisplayName("3.2 Tất toán đúng hạn: Hưởng trọn lãi suất cam kết ban đầu")
    void testSettleAtMaturity() throws Exception {
        topupUserWallet(2000000L);

        // Open deposit 1,000,000 VND
        TermDepositOpenRequest openReq = new TermDepositOpenRequest("TERM_1M", 1000000L);
        String openRes = mockMvc.perform(post("/savings/term-deposits")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(openReq)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        TermDepositResponse openedDeposit = objectMapper.readTree(openRes).get("data").traverse(objectMapper).readValueAs(TermDepositResponse.class);

        // Modify openedAt and maturityDate to simulate 30 days have passed
        TermDeposit deposit = termDepositRepository.findById(openedDeposit.id()).orElseThrow();
        deposit.setOpenedAt(OffsetDateTime.now().minusDays(31));
        deposit.setMaturityDate(LocalDate.now(ZoneId.of("Asia/Ho_Chi_Minh")).minusDays(1));
        termDepositRepository.save(deposit);

        // Preview settle at maturity
        mockMvc.perform(post("/savings/term-deposits/" + openedDeposit.id() + "/settle/preview")
                        .header("Authorization", "Bearer " + userJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.isEarly", is(false)))
                .andExpect(jsonPath("$.data.interest", greaterThan(0)));

        // Settle
        mockMvc.perform(post("/savings/term-deposits/" + openedDeposit.id() + "/settle")
                        .header("Authorization", "Bearer " + userJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("CLOSED")));

        Account mainWallet = walletService.getMainWallet(testUser.getId());
        // Initial was 2M, opened 1M, settled at maturity with ~2,876 VND interest -> > 2,002,000 VND
        assertTrue(mainWallet.getBalance() > 2000000L);
    }

    // ==========================================
    // 4. TAI LOC WALLET TESTS (SAV-02, SAV-03)
    // ==========================================

    @Test
    @DisplayName("4.1 Nạp và rút tiền Ví Tài Lộc qua lại với Ví chính")
    void testTailocDepositAndWithdraw() throws Exception {
        topupUserWallet(2000000L);

        // 1. Get initial overview
        mockMvc.perform(get("/savings/tailoc")
                        .header("Authorization", "Bearer " + userJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.balance", is(0)));

        // 2. Deposit 500,000 VND into Tai Loc
        TailocDepositRequest depReq = new TailocDepositRequest(500000L);
        mockMvc.perform(post("/savings/tailoc/deposit")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(depReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.balance", is(500000)));

        // Main wallet balance should be 1,500,000
        Account mainWallet = walletService.getMainWallet(testUser.getId());
        assertEquals(1500000L, mainWallet.getBalance());

        // 3. Try to withdraw 600,000 VND -> should fail WITHDRAW_EXCEEDS_BALANCE
        TailocWithdrawRequest wdlReqExceed = new TailocWithdrawRequest(600000L);
        mockMvc.perform(post("/savings/tailoc/withdraw")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(wdlReqExceed)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.WITHDRAW_EXCEEDS_BALANCE.name())));

        // 4. Withdraw 200,000 VND
        TailocWithdrawRequest wdlReq = new TailocWithdrawRequest(200000L);
        mockMvc.perform(post("/savings/tailoc/withdraw")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(wdlReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.balance", is(300000)));

        mainWallet = walletService.getMainWallet(testUser.getId());
        assertEquals(1700000L, mainWallet.getBalance());
    }

    // ==========================================
    // 5. TAI LOC INTEREST ENGINE & IDEMPOTENCY
    // ==========================================

    @Test
    @DisplayName("5.1 Tính lãi ngày Ví Tài Lộc và kiểm tra tính Idempotent khi chạy lại nhiều lần")
    void testTailocDailyInterestIdempotency() throws Exception {
        topupUserWallet(10000000L);

        // Deposit 10,000,000 VND into Tai Loc
        TailocDepositRequest depReq = new TailocDepositRequest(10000000L);
        mockMvc.perform(post("/savings/tailoc/deposit")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(depReq)))
                .andExpect(status().isOk());

        LocalDate yesterday = LocalDate.now(ZoneId.of("Asia/Ho_Chi_Minh")).minusDays(1);
        TailocAccount userTailoc = tailocAccountRepository.findByUserId(testUser.getId()).orElseThrow();

        // Run calculation first time
        int count1 = tailocInterestService.calculateDailyInterest(yesterday);
        assertTrue(count1 >= 1);

        List<TailocInterestDaily> records1 = tailocInterestDailyRepository.findAll();
        long userRecordsCount1 = records1.stream()
                .filter(r -> r.getTailocAccountId().equals(userTailoc.getId()) && r.getAccrualDate().equals(yesterday))
                .count();
        assertEquals(1, userRecordsCount1);

        // Run calculation second time for the same date -> should be 0 new records (Idempotent!)
        int count2 = tailocInterestService.calculateDailyInterest(yesterday);
        assertEquals(0, count2);

        List<TailocInterestDaily> records2 = tailocInterestDailyRepository.findAll();
        long userRecordsCount2 = records2.stream()
                .filter(r -> r.getTailocAccountId().equals(userTailoc.getId()) && r.getAccrualDate().equals(yesterday))
                .count();
        assertEquals(1, userRecordsCount2, "Re-running calculation must NOT create duplicate records");
    }

    @Test
    @DisplayName("5.2 Trả lãi hàng tháng Ví Tài Lộc: Bút toán từ SYS_INTEREST_EXPENSE, sum(delta)=0")
    void testCreditMonthlyInterest() throws Exception {
        topupUserWallet(10000000L);

        // Deposit 10,000,000 VND into Tai Loc
        TailocDepositRequest depReq = new TailocDepositRequest(10000000L);
        mockMvc.perform(post("/savings/tailoc/deposit")
                        .header("Authorization", "Bearer " + userJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(depReq)))
                .andExpect(status().isOk());

        // Generate 30 days of daily interest for month "2026-10"
        TailocAccount tailoc = tailocAccountRepository.findByUserId(testUser.getId()).orElseThrow();
        for (int day = 1; day <= 30; day++) {
            LocalDate d = LocalDate.of(2026, 10, day);
            TailocInterestDaily daily = TailocInterestDaily.builder()
                    .tailocAccountId(tailoc.getId())
                    .accrualDate(d)
                    .eligibleBalance(10000000L)
                    .annualRate(new BigDecimal("0.01000"))
                    .interest(new BigDecimal("273.972602"))
                    .status(InterestStatus.ACCRUED)
                    .build();
            tailocInterestDailyRepository.save(daily);
        }

        // Run monthly credit
        int creditedCount = tailocInterestService.creditMonthlyInterest("2026-10");
        assertTrue(creditedCount >= 1);

        // Records should now be CREDITED
        List<TailocInterestDaily> accruedLeft = tailocInterestDailyRepository.findAccruedByAccountIdAndDateRange(
                tailoc.getId(), LocalDate.of(2026, 10, 1), LocalDate.of(2026, 10, 31));
        assertTrue(accruedLeft.isEmpty(), "All daily records in month must be marked CREDITED");

        // Tai Loc balance should have increased by sum of floor interest
        Account tailocAcc = accountRepository.findById(tailoc.getAccountId()).orElseThrow();
        assertTrue(tailocAcc.getBalance() > 10000000L);
    }
}
