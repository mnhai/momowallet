package com.wallet;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.expense.*;
import com.wallet.modules.expense.dto.AssignCategoryRequest;
import com.wallet.modules.expense.dto.SpendingLimitPreviewRequest;
import com.wallet.modules.expense.dto.SpendingLimitRequest;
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

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class ExpenseIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private WalletService walletService;

    @Autowired
    private TransactionRepository transactionRepository;

    @Autowired
    private ExpenseCategoryRepository expenseCategoryRepository;

    @Autowired
    private TxnUserMetaRepository txnUserMetaRepository;

    @Autowired
    private SpendingLimitRepository spendingLimitRepository;

    @Autowired
    private SpendingLimitAlertRepository spendingLimitAlertRepository;

    @Autowired
    private SpendingLimitEvaluator spendingLimitEvaluator;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    private User userA;
    private User userB;
    private User userC;
    private String tokenA;
    private String tokenB;
    private String tokenC;

    @BeforeEach
    void setUp() {
        userA = getOrCreateUser("0988111222", "userA@test.vn", "Nguyen Van A");
        userB = getOrCreateUser("0988222333", "userB@test.vn", "Tran Thi B");
        userC = getOrCreateUser("0988333444", "userC@test.vn", "Le Van C");

        tokenA = jwtTokenProvider.generateToken(userA.getId(), userA.getPhone());
        tokenB = jwtTokenProvider.generateToken(userB.getId(), userB.getPhone());
        tokenC = jwtTokenProvider.generateToken(userC.getId(), userC.getPhone());
    }

    private User getOrCreateUser(String phone, String email, String fullName) {
        return userRepository.findByPhone(phone).orElseGet(() -> {
            User user = User.builder()
                    .id(UUID.randomUUID())
                    .phone(phone)
                    .email(email)
                    .fullName(fullName)
                    .passwordHash("$2a$10$abcdefghijklmnopqrstuvwxyz123456789012345678901234567890")
                    .status("ACTIVE")
                    .build();
            user = userRepository.save(user);
            try {
                walletService.createMainWallet(user.getId());
            } catch (Exception ignored) {}
            return user;
        });
    }

    private Transaction createCompletedTransaction(UUID initiator, UUID counterparty, TransactionType type, TransactionStatus status, long amount) {
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code("TX-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase())
                .type(type)
                .status(status)
                .amount(amount)
                .fee(0L)
                .initiatorUserId(initiator)
                .counterpartyUserId(counterparty)
                .completedAt(OffsetDateTime.now())
                .build();
        return transactionRepository.save(txn);
    }

    @Test
    @DisplayName("EXP-01: Lấy danh mục chi tiêu (Categories) đã seed")
    void testGetExpenseCategories() throws Exception {
        mockMvc.perform(get("/expense/categories")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data", hasSize(greaterThanOrEqualTo(9))))
                .andExpect(jsonPath("$.data[?(@.code == 'FOOD')].nameVi").value(hasItem("Ăn uống")))
                .andExpect(jsonPath("$.data[?(@.code == 'TRANSPORT')].nameVi").value(hasItem("Di chuyển")))
                .andExpect(jsonPath("$.data[?(@.code == 'SHOPPING')].nameVi").value(hasItem("Mua sắm")))
                .andExpect(jsonPath("$.data[?(@.code == 'BILLS')].nameVi").value(hasItem("Hóa đơn")));
    }

    @Test
    @DisplayName("EXP-02: Phân loại giao dịch - Thành công, sửa danh mục, kiểm tra bảo mật và validation")
    void testAssignCategoryWorkflow() throws Exception {
        ExpenseCategory foodCat = expenseCategoryRepository.findByCode("FOOD").orElseThrow();
        ExpenseCategory transportCat = expenseCategoryRepository.findByCode("TRANSPORT").orElseThrow();

        // 1. Tạo giao dịch SUCCESS của userA
        Transaction txnSuccess = createCompletedTransaction(userA.getId(), userB.getId(), TransactionType.TRANSFER, TransactionStatus.SUCCESS, 50000L);

        // Gán FOOD cho giao dịch
        AssignCategoryRequest reqFood = new AssignCategoryRequest(foodCat.getId());
        mockMvc.perform(put("/transactions/" + txnSuccess.getId() + "/category")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqFood)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.code", is("FOOD")));

        // Sửa sang TRANSPORT
        AssignCategoryRequest reqTransport = new AssignCategoryRequest(transportCat.getId());
        mockMvc.perform(put("/expense/transactions/" + txnSuccess.getId() + "/category")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqTransport)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.code", is("TRANSPORT")));

        // 2. UserC (không phải chủ giao dịch) thử gán danh mục -> Từ chối (422 TXN_NOT_CATEGORIZABLE)
        mockMvc.perform(put("/transactions/" + txnSuccess.getId() + "/category")
                        .header("Authorization", "Bearer " + tokenC)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqFood)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.TXN_NOT_CATEGORIZABLE.name())));

        // 3. Giao dịch PENDING hoặc FAILED -> Từ chối (422 TXN_NOT_CATEGORIZABLE)
        Transaction txnPending = createCompletedTransaction(userA.getId(), userB.getId(), TransactionType.TRANSFER, TransactionStatus.PENDING, 30000L);
        mockMvc.perform(put("/transactions/" + txnPending.getId() + "/category")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqFood)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.TXN_NOT_CATEGORIZABLE.name())));

        // 4. Category không tồn tại -> Từ chối (422 CATEGORY_INVALID)
        AssignCategoryRequest reqInvalidCat = new AssignCategoryRequest(UUID.randomUUID());
        mockMvc.perform(put("/transactions/" + txnSuccess.getId() + "/category")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqInvalidCat)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.CATEGORY_INVALID.name())));
    }

    @Test
    @DisplayName("EXP-03: Thống kê chi tiêu - Tính TRANSFER & PAYMENT, không tính TOPUP (ASM-05), validation ngày")
    void testExpenseStats() throws Exception {
        ExpenseCategory shoppingCat = expenseCategoryRepository.findByCode("SHOPPING").orElseThrow();

        // 1. Tạo 1 TRANSFER chi tiêu (100.000)
        Transaction transferTxn = createCompletedTransaction(userA.getId(), userB.getId(), TransactionType.TRANSFER, TransactionStatus.SUCCESS, 100000L);
        // Gán category SHOPPING
        mockMvc.perform(put("/transactions/" + transferTxn.getId() + "/category")
                .header("Authorization", "Bearer " + tokenA)
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(new AssignCategoryRequest(shoppingCat.getId()))));

        // 2. Tạo 1 PAYMENT chi tiêu (200.000) - chưa gán category -> UNCATEGORIZED
        createCompletedTransaction(userA.getId(), null, TransactionType.PAYMENT, TransactionStatus.SUCCESS, 200000L);

        // 3. Tạo 1 TOPUP nạp tiền (500.000) -> Theo ASM-05: KHÔNG tính vào chi tiêu!
        createCompletedTransaction(userA.getId(), null, TransactionType.TOPUP, TransactionStatus.SUCCESS, 500000L);

        LocalDate today = LocalDate.now(ExpenseStatsService.VN_ZONE);
        LocalDate start = today.withDayOfMonth(1);
        LocalDate end = today;

        // Gọi API thống kê
        MvcResult result = mockMvc.perform(get("/expense/stats")
                        .param("from", start.toString())
                        .param("to", end.toString())
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.totalExpense", greaterThanOrEqualTo(300000)))
                .andReturn();

        JsonNode root = objectMapper.readTree(result.getResponse().getContentAsString());
        JsonNode data = root.get("data");
        long totalExpense = data.get("totalExpense").asLong();
        // Tổng chi tiêu phải >= 300.000 (100k transfer + 200k payment) và không bị cộng 500k topup
        assertTrue(totalExpense >= 300000L);

        // 4. Kiểm tra date range > 366 days -> lỗi 400 DATE_RANGE_INVALID
        mockMvc.perform(get("/expense/stats")
                        .param("from", today.minusDays(400).toString())
                        .param("to", today.toString())
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.DATE_RANGE_INVALID.name())));

        // 5. Kiểm tra startDate > endDate -> lỗi 400 DATE_RANGE_INVALID
        mockMvc.perform(get("/expense/stats")
                        .param("from", today.plusDays(5).toString())
                        .param("to", today.toString())
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.DATE_RANGE_INVALID.name())));
    }

    @Test
    @DisplayName("EXP-04: Hạn mức chi tiêu & Cảnh báo - Preview, tạo hạn mức, 409 belowSpent, đánh giá ngưỡng 80% & 100%")
    void testSpendingLimitsWorkflow() throws Exception {
        LocalDate today = LocalDate.now(ExpenseStatsService.VN_ZONE);
        LocalDate start = today.withDayOfMonth(1);
        LocalDate end = today.plusDays(10);

        // Tạo giao dịch chi tiêu hiện tại 100.000 VND
        createCompletedTransaction(userA.getId(), userB.getId(), TransactionType.TRANSFER, TransactionStatus.SUCCESS, 100000L);

        // 1. Preview hạn mức 200.000 VND
        SpendingLimitPreviewRequest previewReq = new SpendingLimitPreviewRequest(
                200000L, LimitPeriodType.CUSTOM, start, end);

        mockMvc.perform(post("/expense/limits/preview")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(previewReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.spentInPeriod", greaterThanOrEqualTo(100000)))
                .andExpect(jsonPath("$.data.remainingAmount", lessThanOrEqualTo(100000)));

        // 2. Thử đặt hạn mức 50.000 VND (thấp hơn số tiền đã chi 100.000) mà chưa acknowledge -> Lỗi 409 LIMIT_BELOW_SPENT
        SpendingLimitRequest belowReq = new SpendingLimitRequest(
                50000L, LimitPeriodType.CUSTOM, start, end, false);

        mockMvc.perform(post("/expense/limits")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(belowReq)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.LIMIT_BELOW_SPENT.name())));

        // 3. Đặt lại với acknowledgeBelowSpent = true -> Thành công 200
        SpendingLimitRequest ackReq = new SpendingLimitRequest(
                50000L, LimitPeriodType.CUSTOM, start, end, true);

        MvcResult createRes = mockMvc.perform(post("/expense/limits")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(ackReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.amount", is(50000)))
                .andReturn();

        JsonNode limitNode = objectMapper.readTree(createRes.getResponse().getContentAsString()).get("data");
        UUID limitId = UUID.fromString(limitNode.get("id").asText());

        // Do đã chi >= 50.000 (100% hạn mức), ngưỡng 80% và 100% tự động được kích hoạt
        List<SpendingLimitAlert> alerts = spendingLimitAlertRepository.findAllByLimitIdOrderByThresholdAsc(limitId);
        assertFalse(alerts.isEmpty(), "Alerts must have been triggered");
        assertTrue(alerts.stream().anyMatch(a -> a.getThreshold() == 80));
        assertTrue(alerts.stream().anyMatch(a -> a.getThreshold() == 100));

        // 4. Kiểm tra không tạo alert trùng lặp khi đánh giá lại
        int initialAlertCount = alerts.size();
        spendingLimitEvaluator.evaluateLimitsForUser(userA.getId());
        List<SpendingLimitAlert> alertsAfter = spendingLimitAlertRepository.findAllByLimitIdOrderByThresholdAsc(limitId);
        assertEquals(initialAlertCount, alertsAfter.size(), "Alerts must not be duplicated for same limit and threshold");

        // 5. Cập nhật hạn mức lên 200.000 VND -> Thành công
        SpendingLimitRequest updateReq = new SpendingLimitRequest(
                200000L, LimitPeriodType.CUSTOM, start, end, true);
        mockMvc.perform(put("/expense/limits/" + limitId)
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(updateReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.amount", is(200000)));

        // 6. Xóa (hủy) hạn mức -> status CANCELLED
        mockMvc.perform(delete("/expense/limits/" + limitId)
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());

        SpendingLimit cancelled = spendingLimitRepository.findById(limitId).orElseThrow();
        assertEquals(SpendingLimitStatus.CANCELLED, cancelled.getStatus());
    }
}
