package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.auth.dto.RegisterCompleteRequest;
import com.wallet.modules.auth.dto.RegisterStartRequest;
import com.wallet.modules.auth.dto.RegisterStartResponse;
import com.wallet.modules.auth.AuthService;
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
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

import static org.hamcrest.Matchers.is;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class WalletLedgerIntegrationTest {

    private static final UUID SYS_CASH_ID = UUID.fromString("00000000-0000-0000-0000-000000000001");
    private static final UUID SYS_BNPL_ID = UUID.fromString("00000000-0000-0000-0000-000000000002");

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private AuthService authService;

    @Autowired
    private StepUpService stepUpService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private AccountRepository accountRepository;

    @Autowired
    private AccountHoldRepository accountHoldRepository;

    @Autowired
    private TransactionRepository transactionRepository;

    @Autowired
    private LedgerEntryRepository ledgerEntryRepository;

    @Autowired
    private LedgerService ledgerService;

    @Autowired
    private HoldService holdService;

    @Autowired
    private LimitService limitService;

    @Autowired
    private WalletService walletService;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @BeforeEach
    void setUp() {
        // Ensure system accounts exist
        if (accountRepository.findById(SYS_CASH_ID).isEmpty()) {
            Account sysCash = Account.builder()
                    .id(SYS_CASH_ID)
                    .type(AccountType.SYS_CASH)
                    .balance(0L)
                    .heldBalance(0L)
                    .currency("VND")
                    .status(AccountStatus.ACTIVE)
                    .allowNegative(true)
                    .build();
            accountRepository.save(sysCash);
        }
        if (accountRepository.findById(SYS_BNPL_ID).isEmpty()) {
            Account sysBnpl = Account.builder()
                    .id(SYS_BNPL_ID)
                    .type(AccountType.SYS_BNPL)
                    .balance(0L)
                    .heldBalance(0L)
                    .currency("VND")
                    .status(AccountStatus.ACTIVE)
                    .allowNegative(true)
                    .build();
            accountRepository.save(sysBnpl);
        }
    }

    private User createTestUserWithWallet(String phone, String email, String fullName) {
        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .email(email)
                .fullName(fullName)
                .passwordHash("$2a$10$abcdefghijklmnopqrstuvwxyz123456789012345678901234567890")
                .status("ACTIVE")
                .build();
        user = userRepository.save(user);
        walletService.createMainWallet(user.getId());
        return user;
    }

    @Test
    @DisplayName("1. Tự động khởi tạo ví chính khi đăng ký tài khoản thành công")
    void testAutoCreateWalletOnRegistration() {
        String phone = "0912345678";
        RegisterStartRequest startReq = new RegisterStartRequest(phone, "wallet_user@test.vn", "Password123@", "Tran Van Vi");
        RegisterStartResponse startRes = authService.registerStart(startReq);

        String otp = OtpService.getLastGeneratedOtp();
        assertNotNull(otp, "OTP must have been generated");

        String authToken = stepUpService.verifyChallenge(startRes.getChallengeId(), "OTP", otp, null);
        assertNotNull(authToken);

        RegisterCompleteRequest compReq = new RegisterCompleteRequest(
                startRes.getRegistrationId(),
                "test-device-wallet-01",
                "ANDROID",
                "Pixel 7"
        );
        var authRes = authService.registerComplete(compReq, authToken, "127.0.0.1", "Wallet-Test-Agent");
        assertNotNull(authRes.getUser());
        UUID userId = authRes.getUser().getId();

        // Verify that MAIN_WALLET was automatically created for this new user
        Account wallet = walletService.getMainWallet(userId);
        assertNotNull(wallet);
        assertEquals(userId, wallet.getOwnerUserId());
        assertEquals(AccountType.MAIN_WALLET, wallet.getType());
        assertEquals(0L, wallet.getBalance());
        assertEquals(0L, wallet.getHeldBalance());
        assertEquals(0L, wallet.getAvailableBalance());
        assertEquals("VND", wallet.getCurrency());
        assertEquals(AccountStatus.ACTIVE, wallet.getStatus());
        assertFalse(wallet.isAllowNegative());
    }

    @Test
    @DisplayName("2. GET /wallet thành công khi có JWT hợp lệ")
    void testGetWalletSuccess() throws Exception {
        User user = createTestUserWithWallet("0912000001", "user1@test.vn", "User One");
        String token = jwtTokenProvider.generateToken(user.getId(), user.getPhone());

        MvcResult result = mockMvc.perform(get("/wallet")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.balance", is(0)))
                .andExpect(jsonPath("$.data.heldBalance", is(0)))
                .andExpect(jsonPath("$.data.availableBalance", is(0)))
                .andExpect(jsonPath("$.data.currency", is("VND")))
                .andExpect(jsonPath("$.data.status", is("ACTIVE")))
                .andReturn();

        JsonNode jsonNode = objectMapper.readTree(result.getResponse().getContentAsString());
        Account wallet = walletService.getMainWallet(user.getId());
        assertEquals(wallet.getId().toString(), jsonNode.path("data").path("id").asText());
    }

    @Test
    @DisplayName("3. GET /wallet trả về 401 UNAUTHORIZED khi không có JWT token")
    void testGetWalletWithoutToken() throws Exception {
        mockMvc.perform(get("/wallet")
                        .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("4. LedgerService.executePosting thành công: Ghi sổ cái kép và cập nhật số dư")
    void testExecutePostingSuccess() {
        User user = createTestUserWithWallet("0912000002", "user2@test.vn", "User Two");
        Account wallet = walletService.getMainWallet(user.getId());

        // Topup 500,000 VND from SYS_CASH to User Wallet
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TOPUP_" + System.currentTimeMillis())
                .type(TransactionType.TOPUP)
                .status(TransactionStatus.SUCCESS)
                .amount(500_000L)
                .initiatorUserId(user.getId())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(SYS_CASH_ID, LedgerDirection.DEBIT, 500_000L, -500_000L),
                new PostEntry(wallet.getId(), LedgerDirection.CREDIT, 500_000L, 500_000L)
        );

        List<LedgerEntry> ledgerEntries = ledgerService.executePosting(txn, entries);
        assertEquals(2, ledgerEntries.size());

        Account updatedWallet = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(500_000L, updatedWallet.getBalance());
        assertEquals(500_000L, updatedWallet.getAvailableBalance());

        Account updatedSysCash = accountRepository.findById(SYS_CASH_ID).orElseThrow();
        assertTrue(updatedSysCash.isAllowNegative());

        List<LedgerEntry> savedEntries = ledgerEntryRepository.findByTransactionId(txn.getId());
        assertEquals(2, savedEntries.size());
    }

    @Test
    @DisplayName("5. LedgerService.executePosting từ chối khi tổng delta != 0 (Bảo đảm bất biến sổ cái kép)")
    void testExecutePostingImbalanceRejected() {
        User user = createTestUserWithWallet("0912000003", "user3@test.vn", "User Three");
        Account wallet = walletService.getMainWallet(user.getId());

        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("IMBALANCE_" + System.currentTimeMillis())
                .type(TransactionType.TRANSFER)
                .status(TransactionStatus.PENDING)
                .amount(100_000L)
                .initiatorUserId(user.getId())
                .build();
        final Transaction savedTxn = transactionRepository.save(txn);

        // Sum(delta) = -100,000 + 90,000 = -10,000 != 0
        List<PostEntry> imbalancedEntries = List.of(
                new PostEntry(SYS_CASH_ID, LedgerDirection.DEBIT, 100_000L, -100_000L),
                new PostEntry(wallet.getId(), LedgerDirection.CREDIT, 90_000L, 90_000L)
        );

        AppException ex = assertThrows(AppException.class, () -> ledgerService.executePosting(savedTxn, imbalancedEntries));
        assertEquals(ErrorCode.INTERNAL_SERVER_ERROR, ex.getErrorCode());
        assertTrue(ex.getMessage().contains("Ledger imbalance"));
    }

    @Test
    @DisplayName("6. LedgerService.executePosting từ chối khi số dư không đủ (INSUFFICIENT_BALANCE)")
    void testExecutePostingInsufficientBalance() {
        User user = createTestUserWithWallet("0912000004", "user4@test.vn", "User Four");
        Account wallet = walletService.getMainWallet(user.getId());
        assertEquals(0L, wallet.getBalance());

        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("WITHDRAW_" + System.currentTimeMillis())
                .type(TransactionType.WITHDRAW)
                .status(TransactionStatus.PENDING)
                .amount(100_000L)
                .initiatorUserId(user.getId())
                .build();
        final Transaction savedTxn = transactionRepository.save(txn);

        // Trừ 100,000 từ ví số dư 0
        List<PostEntry> entries = List.of(
                new PostEntry(wallet.getId(), LedgerDirection.DEBIT, 100_000L, -100_000L),
                new PostEntry(SYS_CASH_ID, LedgerDirection.CREDIT, 100_000L, 100_000L)
        );

        AppException ex = assertThrows(AppException.class, () -> ledgerService.executePosting(savedTxn, entries));
        assertEquals(ErrorCode.INSUFFICIENT_BALANCE, ex.getErrorCode());

        // Kiểm tra số dư ví không đổi
        Account refreshedWallet = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(0L, refreshedWallet.getBalance());
    }

    @Test
    @DisplayName("7. HoldService: createHold, captureHold, releaseHold quản lý held_balance chuẩn xác")
    void testHoldServiceLifecycle() {
        User user = createTestUserWithWallet("0912000005", "user5@test.vn", "User Five");
        Account wallet = walletService.getMainWallet(user.getId());

        // Nạp 1,000,000 vào ví trước
        Transaction topupTxn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TOPUP_HOLD_" + System.currentTimeMillis())
                .type(TransactionType.TOPUP)
                .status(TransactionStatus.SUCCESS)
                .amount(1_000_000L)
                .initiatorUserId(user.getId())
                .build();
        topupTxn = transactionRepository.save(topupTxn);
        ledgerService.executePosting(topupTxn, List.of(
                new PostEntry(SYS_CASH_ID, LedgerDirection.DEBIT, 1_000_000L, -1_000_000L),
                new PostEntry(wallet.getId(), LedgerDirection.CREDIT, 1_000_000L, 1_000_000L)
        ));

        Account reloaded = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(1_000_000L, reloaded.getBalance());
        assertEquals(0L, reloaded.getHeldBalance());
        assertEquals(1_000_000L, reloaded.getAvailableBalance());

        // 1. Create Hold 300,000 VND
        UUID txnId1 = UUID.randomUUID();
        AccountHold hold1 = holdService.createHold(wallet.getId(), txnId1, 300_000L);
        assertNotNull(hold1.getId());
        assertEquals(HoldStatus.ACTIVE, hold1.getStatus());

        reloaded = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(1_000_000L, reloaded.getBalance());
        assertEquals(300_000L, reloaded.getHeldBalance());
        assertEquals(700_000L, reloaded.getAvailableBalance());

        // 2. Thử Hold 800,000 VND (vượt quá khả dụng 700k) -> Phải thất bại
        UUID txnIdFail = UUID.randomUUID();
        assertThrows(AppException.class, () -> holdService.createHold(wallet.getId(), txnIdFail, 800_000L));

        // 3. Capture Hold 300k
        AccountHold capturedHold = holdService.captureHold(txnId1);
        assertEquals(HoldStatus.CAPTURED, capturedHold.getStatus());
        assertNotNull(capturedHold.getResolvedAt());

        reloaded = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(0L, reloaded.getHeldBalance());

        // 4. Create Hold 200,000 VND và sau đó Release
        UUID txnId2 = UUID.randomUUID();
        holdService.createHold(wallet.getId(), txnId2, 200_000L);
        reloaded = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(200_000L, reloaded.getHeldBalance());

        AccountHold releasedHold = holdService.releaseHold(txnId2);
        assertEquals(HoldStatus.RELEASED, releasedHold.getStatus());
        assertNotNull(releasedHold.getResolvedAt());

        reloaded = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(0L, reloaded.getHeldBalance());
        assertEquals(1_000_000L, reloaded.getAvailableBalance());
    }

    @Test
    @DisplayName("8. LimitService: Chặn vượt hạn mức giao dịch 20M/lần và 50M/ngày (BR-10)")
    void testLimitServiceEnforcement() {
        User user = createTestUserWithWallet("0912000006", "user6@test.vn", "User Six");

        // 1. Giao dịch 25,000,000 VND -> Vượt hạn mức 20M/lần -> LIMIT_PER_TXN_EXCEEDED
        AppException exPerTxn = assertThrows(AppException.class, () ->
                limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 25_000_000L)
        );
        assertEquals(ErrorCode.LIMIT_PER_TXN_EXCEEDED, exPerTxn.getErrorCode());

        // 2. Thực hiện 2 lần 20M -> Tổng 40M (hợp lệ)
        assertDoesNotThrow(() -> limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 20_000_000L));
        assertDoesNotThrow(() -> limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 20_000_000L));

        // 3. Thực hiện thêm 1 lần 15M -> Tổng 40M + 15M = 55M > 50M/ngày -> LIMIT_DAILY_EXCEEDED
        AppException exDaily = assertThrows(AppException.class, () ->
                limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 15_000_000L)
        );
        assertEquals(ErrorCode.LIMIT_DAILY_EXCEEDED, exDaily.getErrorCode());

        // 4. Nhưng giao dịch 10M nữa -> Tổng 40M + 10M = 50M (chạm trần ngày) -> Vẫn thành công
        assertDoesNotThrow(() -> limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 10_000_000L));

        // 5. Sau khi đã chạm trần 50M, dù chỉ thêm 1 VND cũng bị chặn
        AppException exDailyExact = assertThrows(AppException.class, () ->
                limitService.checkAndReserveLimit(user.getId(), "TRANSFER", 1L)
        );
        assertEquals(ErrorCode.LIMIT_DAILY_EXCEEDED, exDailyExact.getErrorCode());
    }

    @Test
    @DisplayName("9. Concurrency / Race Condition: 2 thread rút tiền đồng thời từ ví 1.000.000 VND, mỗi lệnh rút 800.000 VND")
    void testConcurrentWithdrawRaceCondition() throws Exception {
        User user = createTestUserWithWallet("0912000007", "user7@test.vn", "User Seven");
        Account wallet = walletService.getMainWallet(user.getId());

        // Nạp sẵn đúng 1.000.000 VND vào ví
        Transaction topupTxn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TOPUP_CONCUR_" + System.currentTimeMillis())
                .type(TransactionType.TOPUP)
                .status(TransactionStatus.SUCCESS)
                .amount(1_000_000L)
                .initiatorUserId(user.getId())
                .build();
        topupTxn = transactionRepository.save(topupTxn);
        ledgerService.executePosting(topupTxn, List.of(
                new PostEntry(SYS_CASH_ID, LedgerDirection.DEBIT, 1_000_000L, -1_000_000L),
                new PostEntry(wallet.getId(), LedgerDirection.CREDIT, 1_000_000L, 1_000_000L)
        ));

        Account initAcc = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(1_000_000L, initAcc.getBalance());

        // Chuẩn bị 2 giao dịch rút tiền đồng thời: mỗi lệnh rút 800,000 VND
        int threadCount = 2;
        ExecutorService executor = Executors.newFixedThreadPool(threadCount);
        CountDownLatch readyLatch = new CountDownLatch(threadCount);
        CountDownLatch startLatch = new CountDownLatch(1);

        AtomicInteger successCount = new AtomicInteger(0);
        AtomicInteger insufficientCount = new AtomicInteger(0);
        AtomicInteger otherErrors = new AtomicInteger(0);

        List<Future<?>> futures = new ArrayList<>();
        for (int i = 0; i < threadCount; i++) {
            final int index = i;
            futures.add(executor.submit(() -> {
                readyLatch.countDown();
                try {
                    startLatch.await(); // Đợi cả 2 thread sẵn sàng rồi cùng bắn đồng thời
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    return;
                }

                Transaction withdrawTxn = Transaction.builder()
                        .id(UUID.randomUUID())
                        .code("CONCUR_WITHDRAW_" + index + "_" + System.currentTimeMillis())
                        .type(TransactionType.WITHDRAW)
                        .status(TransactionStatus.PENDING)
                        .amount(800_000L)
                        .initiatorUserId(user.getId())
                        .build();
                withdrawTxn = transactionRepository.save(withdrawTxn);

                List<PostEntry> entries = List.of(
                        new PostEntry(wallet.getId(), LedgerDirection.DEBIT, 800_000L, -800_000L),
                        new PostEntry(SYS_CASH_ID, LedgerDirection.CREDIT, 800_000L, 800_000L)
                );

                try {
                    ledgerService.executePosting(withdrawTxn, entries);
                    successCount.incrementAndGet();
                } catch (AppException e) {
                    if (e.getErrorCode() == ErrorCode.INSUFFICIENT_BALANCE) {
                        insufficientCount.incrementAndGet();
                    } else {
                        otherErrors.incrementAndGet();
                    }
                } catch (Exception e) {
                    otherErrors.incrementAndGet();
                }
            }));
        }

        readyLatch.await(5, TimeUnit.SECONDS);
        startLatch.countDown(); // Kích hoạt 2 thread cùng lúc!

        for (Future<?> f : futures) {
            f.get(10, TimeUnit.SECONDS);
        }
        executor.shutdown();

        // Kiểm tra kết quả Concurrency:
        // Đúng 1 lệnh thành công, đúng 1 lệnh báo INSUFFICIENT_BALANCE
        assertEquals(1, successCount.get(), "Chỉ duy nhất 1 giao dịch được phép thành công");
        assertEquals(1, insufficientCount.get(), "Giao dịch còn lại phải bị từ chối với INSUFFICIENT_BALANCE");
        assertEquals(0, otherErrors.get(), "Không được có bất kỳ lỗi nào khác");

        // Số dư cuối cùng phải chính xác là 200.000 VND (1.000.000 - 800.000), tuyệt đối không bao giờ âm!
        Account finalAccount = accountRepository.findById(wallet.getId()).orElseThrow();
        assertEquals(200_000L, finalAccount.getBalance(), "Số dư cuối cùng của ví phải đúng bằng 200.000 VND");
        assertEquals(0L, finalAccount.getHeldBalance());
        assertEquals(200_000L, finalAccount.getAvailableBalance());
    }
}
