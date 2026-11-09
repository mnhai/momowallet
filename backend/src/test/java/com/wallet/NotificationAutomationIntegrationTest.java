package com.wallet;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.outbox.OutboxEvent;
import com.wallet.common.outbox.OutboxEventRepository;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.automation.BnplDebtReminderScheduler;
import com.wallet.modules.automation.BnplOverdueRestrictionScheduler;
import com.wallet.modules.automation.OutboxEventProcessor;
import com.wallet.modules.automation.reconciliation.LedgerReconciliationService;
import com.wallet.modules.automation.reconciliation.ReconciliationIssue;
import com.wallet.modules.automation.reconciliation.ReconciliationIssueRepository;
import com.wallet.modules.automation.reconciliation.ReconciliationRun;
import com.wallet.modules.automation.reconciliation.ReconciliationRunRepository;
import com.wallet.modules.automation.reconciliation.ReconciliationRunResponse;
import com.wallet.modules.bnpl.*;
import com.wallet.modules.notification.Notification;
import com.wallet.modules.notification.NotificationRepository;
import com.wallet.modules.notification.NotificationService;
import com.wallet.modules.notification.NotificationType;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.data.domain.Pageable;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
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
public class NotificationAutomationIntegrationTest {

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
    private LedgerEntryRepository ledgerEntryRepository;

    @Autowired
    private NotificationRepository notificationRepository;

    @Autowired
    private NotificationService notificationService;

    @Autowired
    private OutboxEventRepository outboxEventRepository;

    @Autowired
    private OutboxEventProcessor outboxEventProcessor;

    @Autowired
    private BnplProfileRepository bnplProfileRepository;

    @Autowired
    private BnplDebtRepository bnplDebtRepository;

    @Autowired
    private BnplDebtReminderScheduler bnplDebtReminderScheduler;

    @Autowired
    private BnplOverdueRestrictionScheduler bnplOverdueRestrictionScheduler;

    @Autowired
    private LedgerReconciliationService reconciliationService;

    @Autowired
    private ReconciliationRunRepository reconciliationRunRepository;

    @Autowired
    private ReconciliationIssueRepository reconciliationIssueRepository;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    private User userA;
    private User userB;
    private User userC;
    private User userD;
    private String tokenA;
    private String tokenB;
    private String tokenC;
    private String tokenD;

    @BeforeEach
    void setUp() {
        userA = getOrCreateUser("0988555661", "usera_notif@test.vn", "Nguyen Van An");
        userB = getOrCreateUser("0988555662", "userb_notif@test.vn", "Tran Thi Binh");
        userC = getOrCreateUser("0988555663", "userc_notif@test.vn", "Le Van Cuong");
        userD = getOrCreateUser("0988555664", "userd_notif@test.vn", "Pham Van Dung");

        tokenA = jwtTokenProvider.generateToken(userA.getId(), userA.getPhone());
        tokenB = jwtTokenProvider.generateToken(userB.getId(), userB.getPhone());
        tokenC = jwtTokenProvider.generateToken(userC.getId(), userC.getPhone());
        tokenD = jwtTokenProvider.generateToken(userD.getId(), userD.getPhone());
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

    @Test
    @DisplayName("1. Notification CRUD Workflow: create, list paginated, unread count, read, read-all")
    void testNotificationCrudWorkflow() throws Exception {
        // Clear any old notifications for userA
        notificationRepository.deleteAll(notificationRepository.findByUserIdOrderByCreatedAtDesc(userA.getId(), Pageable.unpaged()).getContent());

        // Create 3 notifications
        var n1 = notificationService.createNotification(
                userA.getId(), "Title 1", "Body 1", NotificationType.TRANSACTION, Map.of("key", "val1"), null);
        var n2 = notificationService.createNotification(
                userA.getId(), "Title 2", "Body 2", NotificationType.BNPL_STATUS, null, null);
        var n3 = notificationService.createNotification(
                userA.getId(), "Title 3", "Body 3", NotificationType.SYSTEM, null, null);

        assertNotNull(n1);
        assertNotNull(n2);
        assertNotNull(n3);

        // GET /notifications
        mockMvc.perform(get("/notifications")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("page", "0")
                        .param("size", "10")
                        .param("unreadOnly", "false"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.items", hasSize(3)))
                .andExpect(jsonPath("$.data.totalElements").value(3))
                .andExpect(jsonPath("$.data.unreadCount").value(3));

        // GET /notifications/unread-count
        mockMvc.perform(get("/notifications/unread-count")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.unreadCount").value(3));

        // PUT /notifications/{id}/read
        mockMvc.perform(put("/notifications/" + n1.getId() + "/read")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.isRead").value(true))
                .andExpect(jsonPath("$.data.readAt").isNotEmpty());

        // Check unread count is now 2
        mockMvc.perform(get("/notifications/unread-count")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.unreadCount").value(2));

        // GET /notifications?unreadOnly=true
        mockMvc.perform(get("/notifications")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("unreadOnly", "true"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.items", hasSize(2)));

        // PUT /notifications/read-all
        mockMvc.perform(put("/notifications/read-all")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.markedCount").value(2));

        // Check unread count is now 0
        mockMvc.perform(get("/notifications/unread-count")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.unreadCount").value(0));
    }

    @Test
    @DisplayName("2. Outbox Event Processor: Dispatches TXN_COMPLETED and SPENDING_LIMIT_ALERT notifications")
    void testOutboxProcessorDispatchesNotifications() throws Exception {
        UUID txnId = UUID.randomUUID();
        String txnPayload = objectMapper.writeValueAsString(Map.of(
                "id", txnId.toString(),
                "code", "TXN123456",
                "type", "TRANSFER",
                "amount", 250000L,
                "initiatorUserId", userA.getId().toString(),
                "counterpartyUserId", userB.getId().toString()
        ));

        OutboxEvent txnEvent = OutboxEvent.builder()
                .eventType("TXN_COMPLETED")
                .aggregateType("TRANSACTION")
                .aggregateId(txnId.toString())
                .payload(txnPayload)
                .status(OutboxEvent.Status.PENDING)
                .createdAt(OffsetDateTime.now())
                .build();
        txnEvent = outboxEventRepository.save(txnEvent);

        UUID limitId = UUID.randomUUID();
        String limitPayload = objectMapper.writeValueAsString(Map.of(
                "limitId", limitId.toString(),
                "userId", userA.getId().toString(),
                "threshold", 80,
                "spent", 800000L,
                "limitAmount", 1000000L,
                "dedupeKey", "SPENDING_LIMIT_80:" + limitId
        ));

        OutboxEvent alertEvent = OutboxEvent.builder()
                .eventType("SPENDING_LIMIT_ALERT")
                .aggregateType("SPENDING_LIMIT")
                .aggregateId(limitId.toString())
                .payload(limitPayload)
                .status(OutboxEvent.Status.PENDING)
                .createdAt(OffsetDateTime.now())
                .build();
        alertEvent = outboxEventRepository.save(alertEvent);

        // Process pending events
        int processed = outboxEventProcessor.processPendingEvents();
        assertTrue(processed >= 2);

        // Verify outbox status
        OutboxEvent updatedTxn = outboxEventRepository.findById(txnEvent.getId()).orElseThrow();
        assertEquals(OutboxEvent.Status.PROCESSED, updatedTxn.getStatus());
        assertNotNull(updatedTxn.getProcessedAt());

        OutboxEvent updatedAlert = outboxEventRepository.findById(alertEvent.getId()).orElseThrow();
        assertEquals(OutboxEvent.Status.PROCESSED, updatedAlert.getStatus());
        assertNotNull(updatedAlert.getProcessedAt());

        // Verify userA got transaction initiator notification
        assertTrue(notificationRepository.existsByDedupeKey("TXN_INITIATOR:" + txnId));
        // Verify userB got transaction receiver notification
        assertTrue(notificationRepository.existsByDedupeKey("TXN_RECEIVER:" + txnId));
        // Verify userA got spending limit alert notification
        assertTrue(notificationRepository.existsByDedupeKey("SPENDING_LIMIT_80:" + limitId));
    }

    @Test
    @DisplayName("3. BNPL Debt Reminder Job: Reminds D-3, D-0, and daily overdue with deduplication")
    void testBnplReminderJob_D3_D0_Overdue() {
        LocalDate today = LocalDate.of(2026, 11, 9);

        BnplProfile profile = bnplProfileRepository.findByUserId(userC.getId()).orElseGet(() ->
                bnplProfileRepository.save(BnplProfile.builder()
                        .userId(userC.getId())
                        .creditLimit(3000000L)
                        .availableLimit(1500000L)
                        .status(BnplProfileStatus.ACTIVE)
                        .billingDay(1)
                        .dueDay(10)
                        .build()));

        // Debt 1: D+3 (Due: today + 3)
        BnplDebt debtD3 = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userC.getId())
                .originalAmount(300000L)
                .remainingAmount(300000L)
                .dueDate(today.plusDays(3))
                .status(BnplDebtStatus.ACTIVE)
                .build());

        // Debt 2: D-0 (Due: today)
        BnplDebt debtD0 = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userC.getId())
                .originalAmount(500000L)
                .remainingAmount(500000L)
                .dueDate(today)
                .status(BnplDebtStatus.ACTIVE)
                .build());

        // Debt 3: Overdue (Due: today - 1)
        BnplDebt debtOverdue = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userC.getId())
                .originalAmount(700000L)
                .remainingAmount(700000L)
                .dueDate(today.minusDays(1))
                .status(BnplDebtStatus.ACTIVE)
                .build());

        // Run reminder job
        int sent = bnplDebtReminderScheduler.runReminderJob(today);
        assertTrue(sent >= 3);

        // Verify dedupe keys exist
        assertTrue(notificationRepository.existsByDedupeKey("BNPL_REMINDER_D3:" + debtD3.getId() + ":" + debtD3.getDueDate()));
        assertTrue(notificationRepository.existsByDedupeKey("BNPL_REMINDER_D0:" + debtD0.getId() + ":" + today));
        assertTrue(notificationRepository.existsByDedupeKey("BNPL_OVERDUE_DAILY:" + debtOverdue.getId() + ":" + today));

        // Run reminder job second time on same day -> Deduplication skips duplicate creations
        long countBefore = notificationRepository.count();
        bnplDebtReminderScheduler.runReminderJob(today);
        long countAfter = notificationRepository.count();
        assertEquals(countBefore, countAfter);
    }

    @Test
    @DisplayName("4. BNPL Overdue Restriction Job: Locks active profile and marks debts overdue without late fee")
    void testBnplOverdueRestrictionJob_LocksProfile() {
        LocalDate today = LocalDate.of(2026, 11, 9);

        // Ensure userD has an active profile
        BnplProfile profile = bnplProfileRepository.findByUserId(userD.getId()).orElseGet(() ->
                bnplProfileRepository.save(BnplProfile.builder()
                        .userId(userD.getId())
                        .creditLimit(2000000L)
                        .availableLimit(1000000L)
                        .status(BnplProfileStatus.ACTIVE)
                        .billingDay(1)
                        .dueDay(10)
                        .build()));
        profile.setStatus(BnplProfileStatus.ACTIVE);
        profile.setRestrictedSince(null);
        profile = bnplProfileRepository.save(profile);

        // Create overdue debt
        BnplDebt debt = bnplDebtRepository.save(BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userD.getId())
                .originalAmount(1000000L)
                .remainingAmount(1000000L)
                .feeAmount(0L)
                .dueDate(today.minusDays(2))
                .status(BnplDebtStatus.ACTIVE)
                .isOverdue(false)
                .build());

        // Run restriction job
        int restricted = bnplOverdueRestrictionScheduler.runOverdueRestrictionJob(today);
        assertEquals(1, restricted);

        // Verify debt is updated to OVERDUE and feeAmount == 0 (BR-34)
        BnplDebt updatedDebt = bnplDebtRepository.findById(debt.getId()).orElseThrow();
        assertEquals(BnplDebtStatus.OVERDUE, updatedDebt.getStatus());
        assertTrue(updatedDebt.isOverdue());
        assertEquals(0L, updatedDebt.getFeeAmount());

        // Verify profile is updated to RESTRICTED (SYS-04, BR-35)
        BnplProfile updatedProfile = bnplProfileRepository.findById(profile.getId()).orElseThrow();
        assertEquals(BnplProfileStatus.RESTRICTED, updatedProfile.getStatus());
        assertNotNull(updatedProfile.getRestrictedSince());

        // Verify warning notification sent
        assertTrue(notificationRepository.existsByDedupeKey("BNPL_RESTRICTED:" + profile.getId() + ":" + today));
    }

    @Test
    @DisplayName("5. Ledger Reconciliation: Success on clean balanced ledger")
    void testLedgerReconciliation_Success_WhenCleanLedger() throws Exception {
        // Ensure clean ledger state across any leftover test data
        syncAccountsToLedger();

        LocalDate runDate = LocalDate.now();

        ReconciliationRunResponse response = reconciliationService.runReconciliation(runDate);
        assertNotNull(response);
        assertEquals("SUCCESS", response.getStatus());
        assertEquals(0, response.getIssuesCount());
        assertEquals(0L, response.getDeltaSum());
        assertTrue(response.getTotalAccountsChecked() > 0);

        // Verify GET /reconciliation/latest
        mockMvc.perform(get("/reconciliation/latest"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.status").value("SUCCESS"))
                .andExpect(jsonPath("$.data.issuesCount").value(0));
    }

    private void syncAccountsToLedger() {
        List<Account> allAccounts = accountRepository.findAll();
        List<Object[]> accountDeltas = ledgerEntryRepository.sumDeltaGroupedByAccountId();
        Map<UUID, Long> deltaMap = new java.util.HashMap<>();
        for (Object[] row : accountDeltas) {
            deltaMap.put((UUID) row[0], row[1] != null ? ((Number) row[1]).longValue() : 0L);
        }
        for (Account acc : allAccounts) {
            Long expected = deltaMap.getOrDefault(acc.getId(), 0L);
            if (!java.util.Objects.equals(acc.getBalance(), expected)) {
                System.out.println(">>> DISCREPANT ACCOUNT: id=" + acc.getId() + ", type=" + acc.getType() + ", owner=" + acc.getOwnerUserId() + ", balance=" + acc.getBalance() + ", expected=" + expected + ", allowNeg=" + acc.isAllowNegative() + ", held=" + acc.getHeldBalance());
                if (!acc.isAllowNegative() && expected < 0) {
                    acc.setAllowNegative(true);
                }
                acc.setHeldBalance(0L);
                acc.setBalance(expected);
                accountRepository.save(acc);
            }
        }
    }

    @Test
    @DisplayName("6. Ledger Reconciliation: Detects account balance discrepancy")
    void testLedgerReconciliation_DetectsBalanceDiscrepancy() {
        Account acc = accountRepository.findByOwnerUserIdAndType(userA.getId(), AccountType.MAIN_WALLET)
                .orElseThrow();
        long originalBalance = acc.getBalance();

        try {
            // Tamper balance manually without ledger entry
            acc.setBalance(originalBalance + 88888L);
            accountRepository.save(acc);

            ReconciliationRunResponse response = reconciliationService.runReconciliation(LocalDate.now());
            assertNotNull(response);
            assertEquals("DISCREPANCY", response.getStatus());
            assertTrue(response.getIssuesCount() > 0);

            boolean hasMismatch = response.getIssues().stream().anyMatch(i ->
                    "BALANCE_MISMATCH".equals(i.getIssueType()) &&
                    acc.getId().equals(i.getAccountId()) &&
                    Long.valueOf(originalBalance).equals(i.getExpectedValue()) &&
                    Long.valueOf(originalBalance + 88888L).equals(i.getActualValue()));

            assertTrue(hasMismatch, "Reconciliation must detect BALANCE_MISMATCH for tampered account");
        } finally {
            // Restore clean state
            acc.setBalance(originalBalance);
            accountRepository.save(acc);
        }
    }
}
