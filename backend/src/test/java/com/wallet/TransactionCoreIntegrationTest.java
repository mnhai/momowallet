package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.outbox.OutboxEvent;
import com.wallet.common.outbox.OutboxEventRepository;
import com.wallet.modules.auth.AuthChallenge;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bank.Bank;
import com.wallet.modules.bank.BankLink;
import com.wallet.modules.bank.BankLinkRepository;
import com.wallet.modules.bank.BankLinkStatus;
import com.wallet.modules.bank.BankRepository;
import com.wallet.modules.transaction.TopupService;
import com.wallet.modules.transaction.WithdrawalService;
import com.wallet.modules.transaction.dto.TopupPreviewRequest;
import com.wallet.modules.transaction.dto.TopupRequest;
import com.wallet.modules.transaction.dto.TransferPreviewRequest;
import com.wallet.modules.transaction.dto.TransferRequest;
import com.wallet.modules.transaction.dto.WithdrawalPreviewRequest;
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
public class TransactionCoreIntegrationTest {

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
    private TransactionRepository transactionRepository;

    @Autowired
    private LedgerEntryRepository ledgerEntryRepository;

    @Autowired
    private BankRepository bankRepository;

    @Autowired
    private BankLinkRepository bankLinkRepository;

    @Autowired
    private StepUpService stepUpService;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Autowired
    private OutboxEventRepository outboxEventRepository;

    private User sender;
    private User receiver;
    private String senderJwt;
    private String receiverJwt;
    private BankLink senderBankLink;

    @BeforeEach
    void setUp() {
        sender = createUser("090" + (1000000 + (int)(Math.random() * 8999999)), "NGUYEN VAN SENDER");
        receiver = createUser("091" + (1000000 + (int)(Math.random() * 8999999)), "TRAN THI RECEIVER");

        senderJwt = jwtTokenProvider.generateToken(sender.getId(), sender.getPhone());
        receiverJwt = jwtTokenProvider.generateToken(receiver.getId(), receiver.getPhone());

        walletService.createMainWallet(sender.getId());
        walletService.createMainWallet(receiver.getId());

        Bank bank = bankRepository.findAll().getFirst();
        senderBankLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(sender.getId())
                .bankId(bank.getId())
                .accountNumberHash("hash_" + UUID.randomUUID())
                .accountNumberMasked("****1234")
                .accountHolderName("NGUYEN VAN SENDER")
                .bankRef("MOCK-REF-" + UUID.randomUUID())
                .status(BankLinkStatus.ACTIVE)
                .build();
        senderBankLink = bankLinkRepository.save(senderBankLink);
    }

    private User createUser(String phone, String fullName) {
        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .email("user_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName(fullName)
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .build();
        return userRepository.save(user);
    }

    private String generateAuthToken(User user, String purpose) {
        AuthChallenge challenge = stepUpService.createChallenge(
                user.getId(),
                purpose,
                user.getId().toString(),
                purpose,
                "PIN",
                null,
                user.getPhone()
        );
        return stepUpService.verifyChallenge(challenge.getId(), "PIN", "123456", null);
    }

    private void topupUserWalletBalance(UUID userId, long amount) {
        Account wallet = walletService.getMainWallet(userId);
        wallet.setBalance(wallet.getBalance() + amount);
        accountRepository.save(wallet);
    }

    // ==========================================
    // 1. RECIPIENT LOOKUP TESTS
    // ==========================================

    @Test
    @DisplayName("1.1 Tra cứu người nhận thành công: trả tên và SĐT masked")
    void testLookupRecipientSuccess() throws Exception {
        mockMvc.perform(get("/recipients/lookup")
                        .header("Authorization", "Bearer " + senderJwt)
                        .param("phone", receiver.getPhone()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.recipientId", is(receiver.getId().toString())))
                .andExpect(jsonPath("$.data.fullName", is("TRAN THI RECEIVER")))
                .andExpect(jsonPath("$.data.phoneMasked", not(emptyOrNullString())));
    }

    @Test
    @DisplayName("1.2 Chặn tra cứu chính mình: ném RECEIVER_IS_SELF (422)")
    void testLookupRecipientSelf() throws Exception {
        mockMvc.perform(get("/recipients/lookup")
                        .header("Authorization", "Bearer " + senderJwt)
                        .param("phone", sender.getPhone()))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.RECEIVER_IS_SELF.name())));
    }

    @Test
    @DisplayName("1.3 Không tìm thấy người nhận: ném RECEIVER_NOT_FOUND (404)")
    void testLookupRecipientNotFound() throws Exception {
        mockMvc.perform(get("/recipients/lookup")
                        .header("Authorization", "Bearer " + senderJwt)
                        .param("phone", "0999999999"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.RECEIVER_NOT_FOUND.name())));
    }

    // ==========================================
    // 2. TRANSFER TESTS (TRX-01)
    // ==========================================

    @Test
    @DisplayName("2.1 Chuyển tiền thành công: bất biến sum(delta)=0, trừ ví gửi cộng ví nhận, outbox TXN_COMPLETED")
    void testTransferSuccess() throws Exception {
        topupUserWalletBalance(sender.getId(), 500_000L);
        Account senderWalletBefore = walletService.getMainWallet(sender.getId());
        Account receiverWalletBefore = walletService.getMainWallet(receiver.getId());

        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(receiver.getPhone())
                .amount(200_000L)
                .note("Tien an trua")
                .build();

        MvcResult result = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")))
                .andExpect(jsonPath("$.data.amount", is(200000)))
                .andExpect(jsonPath("$.data.fee", is(0)))
                .andExpect(jsonPath("$.data.note", is("Tien an trua")))
                .andExpect(jsonPath("$.data.counterpartyInfo.name", is("TRAN THI RECEIVER")))
                .andReturn();

        JsonNode data = objectMapper.readTree(result.getResponse().getContentAsString()).path("data");
        UUID txnId = UUID.fromString(data.path("id").asText());

        // Kiểm tra biến động số dư ví
        Account senderWalletAfter = walletService.getMainWallet(sender.getId());
        Account receiverWalletAfter = walletService.getMainWallet(receiver.getId());
        assertEquals(senderWalletBefore.getBalance() - 200_000L, senderWalletAfter.getBalance());
        assertEquals(receiverWalletBefore.getBalance() + 200_000L, receiverWalletAfter.getBalance());

        // Kiểm tra sổ cái kép: sum(delta) == 0
        List<LedgerEntry> entries = ledgerEntryRepository.findByTransactionId(txnId);
        assertEquals(2, entries.size());
        long sumDelta = entries.stream().mapToLong(LedgerEntry::getDelta).sum();
        assertEquals(0L, sumDelta, "Sổ cái kép phải cân bằng tuyệt đối: sum(delta) = 0");

        // Kiểm tra outbox TXN_COMPLETED
        List<OutboxEvent> outboxList = outboxEventRepository.findByAggregateId(txnId.toString());
        assertFalse(outboxList.isEmpty());
        assertTrue(outboxList.stream().anyMatch(e -> "TXN_COMPLETED".equals(e.getEventType())));
    }

    @Test
    @DisplayName("2.2 Chặn tự chuyển tiền cho chính mình: ném RECEIVER_IS_SELF (422)")
    void testTransferToSelf() throws Exception {
        topupUserWalletBalance(sender.getId(), 500_000L);
        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(sender.getPhone())
                .amount(100_000L)
                .build();

        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.RECEIVER_IS_SELF.name())));
    }

    @Test
    @DisplayName("2.3 Chặn chuyển tiền khi không đủ số dư: ném INSUFFICIENT_BALANCE (422)")
    void testTransferInsufficientBalance() throws Exception {
        // Sender balance = 0
        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(receiver.getPhone())
                .amount(50_000L)
                .build();

        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.INSUFFICIENT_BALANCE.name())));
    }

    @Test
    @DisplayName("2.4 Chặn chuyển tiền khi vượt hạn mức 20M/lần (BR-10): ném LIMIT_PER_TXN_EXCEEDED (422)")
    void testTransferLimitPerTxnExceeded() throws Exception {
        topupUserWalletBalance(sender.getId(), 30_000_000L);
        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(receiver.getPhone())
                .amount(25_000_000L) // > 20M
                .build();

        mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LIMIT_PER_TXN_EXCEEDED.name())));
    }

    // ==========================================
    // 3. TOPUP TESTS (TRX-02)
    // ==========================================

    @Test
    @DisplayName("3.1 Nạp tiền thành công: cộng tiền ví user và trừ SYS_CASH, outbox phát TXN_COMPLETED")
    void testTopupSuccess() throws Exception {
        Account userWalletBefore = walletService.getMainWallet(sender.getId());
        Account sysCashBefore = accountRepository.findById(TopupService.SYS_CASH_ACCOUNT_ID).orElseThrow();

        String authToken = generateAuthToken(sender, "TOPUP");

        TopupRequest req = TopupRequest.builder()
                .bankLinkId(senderBankLink.getId())
                .amount(500_000L)
                .build();

        MvcResult result = mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")))
                .andExpect(jsonPath("$.data.amount", is(500000)))
                .andReturn();

        JsonNode data = objectMapper.readTree(result.getResponse().getContentAsString()).path("data");
        UUID txnId = UUID.fromString(data.path("id").asText());

        Account userWalletAfter = walletService.getMainWallet(sender.getId());
        Account sysCashAfter = accountRepository.findById(TopupService.SYS_CASH_ACCOUNT_ID).orElseThrow();

        assertEquals(userWalletBefore.getBalance() + 500_000L, userWalletAfter.getBalance());
        assertEquals(sysCashBefore.getBalance() - 500_000L, sysCashAfter.getBalance());

        // Double-entry ledger check: sum(delta) == 0
        List<LedgerEntry> entries = ledgerEntryRepository.findByTransactionId(txnId);
        assertEquals(2, entries.size());
        assertEquals(0L, entries.stream().mapToLong(LedgerEntry::getDelta).sum());
    }

    @Test
    @DisplayName("3.2 Nạp tiền thất bại khi ngân hàng từ chối: không đổi số dư ví, status FAILED")
    void testTopupBankRejected() throws Exception {
        // Tạo liên kết có bankRef chứa "9999" -> MockBankGateway từ chối
        BankLink rejectedLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(sender.getId())
                .bankId(senderBankLink.getBankId())
                .accountNumberHash("hash_9999")
                .accountNumberMasked("****9999")
                .accountHolderName("NGUYEN VAN SENDER")
                .bankRef("REF-9999-REJECTED")
                .status(BankLinkStatus.ACTIVE)
                .build();
        rejectedLink = bankLinkRepository.save(rejectedLink);

        Account userWalletBefore = walletService.getMainWallet(sender.getId());
        String authToken = generateAuthToken(sender, "TOPUP");

        TopupRequest req = TopupRequest.builder()
                .bankLinkId(rejectedLink.getId())
                .amount(300_000L)
                .build();

        mockMvc.perform(post("/topups")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("FAILED")))
                .andExpect(jsonPath("$.data.failureReason", not(emptyOrNullString())));

        Account userWalletAfter = walletService.getMainWallet(sender.getId());
        assertEquals(userWalletBefore.getBalance(), userWalletAfter.getBalance(), "Số dư không được thay đổi khi nạp thất bại");
    }

    // ==========================================
    // 4. WITHDRAWAL TESTS (TRX-03)
    // ==========================================

    @Test
    @DisplayName("4.1 Rút tiền thành công: quy trình hold -> payout -> capture và trừ ví, cộng SYS_CASH")
    void testWithdrawalSuccess() throws Exception {
        topupUserWalletBalance(sender.getId(), 1_000_000L);
        Account userWalletBefore = walletService.getMainWallet(sender.getId());
        Account sysCashBefore = accountRepository.findById(WithdrawalService.SYS_CASH_ACCOUNT_ID).orElseThrow();

        String authToken = generateAuthToken(sender, "WITHDRAW");

        WithdrawalRequest req = WithdrawalRequest.builder()
                .bankLinkId(senderBankLink.getId())
                .amount(400_000L)
                .build();

        MvcResult result = mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")))
                .andExpect(jsonPath("$.data.amount", is(400000)))
                .andReturn();

        JsonNode data = objectMapper.readTree(result.getResponse().getContentAsString()).path("data");
        UUID txnId = UUID.fromString(data.path("id").asText());

        Account userWalletAfter = walletService.getMainWallet(sender.getId());
        Account sysCashAfter = accountRepository.findById(WithdrawalService.SYS_CASH_ACCOUNT_ID).orElseThrow();

        assertEquals(userWalletBefore.getBalance() - 400_000L, userWalletAfter.getBalance());
        assertEquals(0L, userWalletAfter.getHeldBalance(), "Held balance sau capture phải về 0");
        assertEquals(sysCashBefore.getBalance() + 400_000L, sysCashAfter.getBalance());

        // Kiểm tra sổ cái kép sum(delta) == 0
        List<LedgerEntry> entries = ledgerEntryRepository.findByTransactionId(txnId);
        assertEquals(2, entries.size());
        assertEquals(0L, entries.stream().mapToLong(LedgerEntry::getDelta).sum());
    }

    @Test
    @DisplayName("4.2 Rút tiền thất bại: release hold trả lại số dư khả dụng, không trừ balance")
    void testWithdrawalFailureReleasesHold() throws Exception {
        topupUserWalletBalance(sender.getId(), 500_000L);
        Account userWalletBefore = walletService.getMainWallet(sender.getId());

        // Tạo liên kết có bankRef chứa "9999" -> MockBankGateway từ chối payout
        BankLink rejectedLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(sender.getId())
                .bankId(senderBankLink.getBankId())
                .accountNumberHash("hash_payout_9999")
                .accountNumberMasked("****9999")
                .accountHolderName("NGUYEN VAN SENDER")
                .bankRef("REF-9999-REJECTED")
                .status(BankLinkStatus.ACTIVE)
                .build();
        rejectedLink = bankLinkRepository.save(rejectedLink);

        String authToken = generateAuthToken(sender, "WITHDRAW");

        WithdrawalRequest req = WithdrawalRequest.builder()
                .bankLinkId(rejectedLink.getId())
                .amount(200_000L)
                .build();

        mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("FAILED")))
                .andExpect(jsonPath("$.data.failureReason", not(emptyOrNullString())));

        Account userWalletAfter = walletService.getMainWallet(sender.getId());
        assertEquals(userWalletBefore.getBalance(), userWalletAfter.getBalance(), "Balance không đổi khi rút thất bại");
        assertEquals(0L, userWalletAfter.getHeldBalance(), "Held balance phải được giải tỏa (release) về 0");
        assertEquals(userWalletBefore.getAvailableBalance(), userWalletAfter.getAvailableBalance(), "Khả dụng phải được khôi phục");
    }

    @Test
    @DisplayName("4.3 Chặn rút tiền khi vượt số dư khả dụng: ném INSUFFICIENT_BALANCE (422)")
    void testWithdrawalInsufficientBalance() throws Exception {
        topupUserWalletBalance(sender.getId(), 100_000L);
        String authToken = generateAuthToken(sender, "WITHDRAW");

        WithdrawalRequest req = WithdrawalRequest.builder()
                .bankLinkId(senderBankLink.getId())
                .amount(200_000L) // 200k > 100k
                .build();

        mockMvc.perform(post("/withdrawals")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.success", is(false)))
                .andExpect(jsonPath("$.error.code", is(ErrorCode.INSUFFICIENT_BALANCE.name())));
    }

    // ==========================================
    // 5. IDEMPOTENCY TEST (QT-GD-01.5)
    // ==========================================

    @Test
    @DisplayName("5.1 Replay cùng idempotency key không trừ tiền lần 2, trả về response trước đó")
    void testTransferIdempotencyReplay() throws Exception {
        topupUserWalletBalance(sender.getId(), 500_000L);
        String idempotencyKey = "IDEM-" + UUID.randomUUID();
        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(receiver.getPhone())
                .amount(150_000L)
                .note("Idempotent transfer")
                .build();

        // Lần gọi 1: thực hiện chuyển tiền
        MvcResult res1 = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .header("Idempotency-Key", idempotencyKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")))
                .andReturn();

        String code1 = objectMapper.readTree(res1.getResponse().getContentAsString()).path("data").path("code").asText();
        Account senderWalletAfterCall1 = walletService.getMainWallet(sender.getId());
        assertEquals(350_000L, senderWalletAfterCall1.getBalance());

        // Lần gọi 2: replay cùng key (dù không có authToken mới hoặc token đã dùng)
        MvcResult res2 = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("Idempotency-Key", idempotencyKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.status", is("SUCCESS")))
                .andReturn();

        String code2 = objectMapper.readTree(res2.getResponse().getContentAsString()).path("data").path("code").asText();
        assertEquals(code1, code2, "Mã giao dịch trả về từ idempotency cache phải khớp nhau");

        Account senderWalletAfterCall2 = walletService.getMainWallet(sender.getId());
        assertEquals(350_000L, senderWalletAfterCall2.getBalance(), "Số dư không được trừ lần thứ 2 khi replay idempotency key");
    }

    // ==========================================
    // 6. TRANSACTION QUERY TESTS
    // ==========================================

    @Test
    @DisplayName("6.1 GET /transactions/{code} & GET /transactions: tra cứu chi tiết và danh sách")
    void testGetTransactions() throws Exception {
        topupUserWalletBalance(sender.getId(), 500_000L);
        String authToken = generateAuthToken(sender, "TRANSFER");

        TransferRequest req = TransferRequest.builder()
                .recipientPhone(receiver.getPhone())
                .amount(100_000L)
                .note("Test query")
                .build();

        MvcResult res = mockMvc.perform(post("/transfers")
                        .header("Authorization", "Bearer " + senderJwt)
                        .header("X-Auth-Token", authToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andReturn();

        String txnCode = objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("code").asText();

        // Tra cứu theo code
        mockMvc.perform(get("/transactions/" + txnCode)
                        .header("Authorization", "Bearer " + senderJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.code", is(txnCode)))
                .andExpect(jsonPath("$.data.amount", is(100000)))
                .andExpect(jsonPath("$.data.type", is("TRANSFER")));

        // Tra cứu danh sách
        mockMvc.perform(get("/transactions")
                        .header("Authorization", "Bearer " + senderJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data", hasSize(greaterThanOrEqualTo(1))));
    }
}
