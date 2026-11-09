package com.wallet.modules.automation;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.outbox.OutboxEvent;
import com.wallet.common.outbox.OutboxEventRepository;
import com.wallet.modules.notification.NotificationService;
import com.wallet.modules.notification.NotificationType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class OutboxEventProcessor {

    private static final Logger log = LoggerFactory.getLogger(OutboxEventProcessor.class);

    private final OutboxEventRepository outboxEventRepository;
    private final NotificationService notificationService;
    private final ObjectMapper objectMapper;

    public OutboxEventProcessor(OutboxEventRepository outboxEventRepository,
                                NotificationService notificationService,
                                ObjectMapper objectMapper) {
        this.outboxEventRepository = outboxEventRepository;
        this.notificationService = notificationService;
        this.objectMapper = objectMapper;
    }

    @Scheduled(fixedDelay = 5000) // Poll every 5 seconds
    public void scheduledProcessPendingEvents() {
        processPendingEvents();
    }

    @Transactional
    public int processPendingEvents() {
        List<OutboxEvent> pendingEvents = outboxEventRepository.findByStatusOrderByCreatedAtAsc(
                OutboxEvent.Status.PENDING, PageRequest.of(0, 50));

        if (pendingEvents.isEmpty()) {
            return 0;
        }

        int processedCount = 0;
        for (OutboxEvent event : pendingEvents) {
            try {
                handleEvent(event);
                event.setStatus(OutboxEvent.Status.PROCESSED);
                event.setProcessedAt(OffsetDateTime.now());
                event.setLastError(null);
                outboxEventRepository.save(event);
                processedCount++;
            } catch (Exception e) {
                log.error("Failed to process outbox event id={}, type={}: {}",
                        event.getId(), event.getEventType(), e.getMessage(), e);
                event.setRetryCount(event.getRetryCount() != null ? event.getRetryCount() + 1 : 1);
                event.setLastError(e.getMessage());
                if (event.getRetryCount() >= 5) {
                    event.setStatus(OutboxEvent.Status.FAILED);
                }
                outboxEventRepository.save(event);
            }
        }

        return processedCount;
    }

    private void handleEvent(OutboxEvent event) throws Exception {
        String eventType = event.getEventType();
        if (eventType == null) return;

        JsonNode root = objectMapper.readTree(event.getPayload());

        switch (eventType) {
            case "TXN_COMPLETED" -> handleTxnCompleted(event, root);
            case "SPENDING_LIMIT_ALERT" -> handleSpendingLimitAlert(event, root);
            case "GROUP_MEMBER_INVITED" -> handleGroupMemberInvited(event, root);
            case "GROUP_MEMBER_JOINED", "GROUP_MEMBER_LEFT", "GROUP_MEMBER_REMOVED",
                 "GROUP_FUND_CREATED", "GROUP_FUND_DISSOLVED", "GROUP_FUND_TOPUP", "GROUP_FUND_WITHDRAW" ->
                    handleGroupFundEvent(event, root);
            case "BNPL_PROFILE_REGISTERED", "BNPL_PAYMENT_COMPLETED", "BNPL_REPAYMENT_COMPLETED" ->
                    handleBnplEvent(event, root);
            default -> log.debug("Unhandled outbox event type: {}", eventType);
        }
    }

    private void handleTxnCompleted(OutboxEvent event, JsonNode root) {
        String initiatorStr = getTextField(root, "initiatorUserId");
        String counterpartyStr = getTextField(root, "counterpartyUserId");
        String code = getTextField(root, "code");
        long amount = root.path("amount").asLong(0L);
        String txnType = getTextField(root, "type");
        if (txnType == null) txnType = "TRANSFER";

        // Notify initiator
        if (initiatorStr != null && !initiatorStr.isBlank()) {
            UUID initiatorId = UUID.fromString(initiatorStr);
            String title = "Biến động số dư";
            String body;
            if ("TOPUP".equalsIgnoreCase(txnType)) {
                body = String.format("Nạp tiền thành công: +%d VND (Mã GD: %s)", amount, code);
            } else {
                body = String.format("Giao dịch thành công: -%d VND (Mã GD: %s)", amount, code);
            }

            Map<String, Object> data = new HashMap<>();
            data.put("transactionId", event.getAggregateId());
            data.put("code", code);
            data.put("amount", amount);
            data.put("type", txnType);

            notificationService.createNotification(
                    initiatorId,
                    title,
                    body,
                    NotificationType.TRANSACTION,
                    data,
                    "TXN_INITIATOR:" + event.getAggregateId()
            );
        }

        // Notify counterparty (if different from initiator)
        if (counterpartyStr != null && !counterpartyStr.isBlank() && !counterpartyStr.equals(initiatorStr)) {
            UUID receiverId = UUID.fromString(counterpartyStr);
            String title = "Biến động số dư";
            String body = String.format("Nhận tiền thành công: +%d VND (Mã GD: %s)", amount, code);

            Map<String, Object> data = new HashMap<>();
            data.put("transactionId", event.getAggregateId());
            data.put("code", code);
            data.put("amount", amount);
            data.put("type", txnType);

            notificationService.createNotification(
                    receiverId,
                    title,
                    body,
                    NotificationType.TRANSACTION,
                    data,
                    "TXN_RECEIVER:" + event.getAggregateId()
            );
        }
    }

    private void handleSpendingLimitAlert(OutboxEvent event, JsonNode root) {
        String userIdStr = getTextField(root, "userId");
        if (userIdStr == null || userIdStr.isBlank()) return;

        UUID userId = UUID.fromString(userIdStr);
        int threshold = root.path("threshold").asInt(80);
        long spent = root.path("spent").asLong(0L);
        long limitAmount = root.path("limitAmount").asLong(0L);
        String dedupeKey = getTextField(root, "dedupeKey");

        NotificationType nType = threshold >= 100
                ? NotificationType.SPENDING_LIMIT_100
                : NotificationType.SPENDING_LIMIT_80;

        String title = "Cảnh báo hạn mức chi tiêu";
        String body = String.format("Bạn đã chi tiêu đạt %d%% hạn mức (%d/%d VND)",
                threshold, spent, limitAmount);

        Map<String, Object> data = new HashMap<>();
        data.put("limitId", getTextField(root, "limitId"));
        data.put("threshold", threshold);
        data.put("spent", spent);
        data.put("limitAmount", limitAmount);

        notificationService.createNotification(userId, title, body, nType, data, dedupeKey);
    }

    private void handleGroupMemberInvited(OutboxEvent event, JsonNode root) {
        String inviteeStr = getTextField(root, "inviteeUserId");
        if (inviteeStr == null || inviteeStr.isBlank()) return;

        UUID inviteeId = UUID.fromString(inviteeStr);
        String fundId = getTextField(root, "fundId");
        String dedupeKey = "GROUP_INVITE:" + event.getAggregateId();

        Map<String, Object> data = new HashMap<>();
        data.put("invitationId", event.getAggregateId());
        data.put("fundId", fundId);

        notificationService.createNotification(
                inviteeId,
                "Lời mời tham gia quỹ nhóm",
                "Bạn vừa nhận được một lời mời tham gia quỹ nhóm. Hãy mở ứng dụng để kiểm tra chi tiết.",
                NotificationType.GROUP_INVITE,
                data,
                dedupeKey
        );
    }

    private void handleGroupFundEvent(OutboxEvent event, JsonNode root) {
        String userIdStr = getTextField(root, "userId");
        if (userIdStr == null || userIdStr.isBlank()) {
            userIdStr = getTextField(root, "leaderUserId");
        }
        if (userIdStr == null || userIdStr.isBlank()) return;

        UUID userId = UUID.fromString(userIdStr);
        String dedupeKey = "GROUP_EVENT:" + event.getId();

        Map<String, Object> data = new HashMap<>();
        data.put("fundId", event.getAggregateId());
        data.put("eventType", event.getEventType());

        notificationService.createNotification(
                userId,
                "Thông báo quỹ nhóm",
                "Có cập nhật mới từ quỹ nhóm của bạn: " + event.getEventType(),
                NotificationType.GROUP_EVENT,
                data,
                dedupeKey
        );
    }

    private void handleBnplEvent(OutboxEvent event, JsonNode root) {
        String userIdStr = getTextField(root, "userId");
        if (userIdStr == null || userIdStr.isBlank()) return;

        UUID userId = UUID.fromString(userIdStr);
        String eventType = event.getEventType();

        if ("BNPL_PROFILE_REGISTERED".equals(eventType)) {
            notificationService.createNotification(
                    userId,
                    "Ví trả sau đã kích hoạt",
                    "Hồ sơ Ví trả sau của bạn đã được kích hoạt thành công.",
                    NotificationType.BNPL_STATUS,
                    Map.of("profileId", event.getAggregateId()),
                    "BNPL_REGISTERED:" + event.getAggregateId()
            );
        } else {
            notificationService.createNotification(
                    userId,
                    "Giao dịch Ví trả sau",
                    "Giao dịch Ví trả sau của bạn đã được xử lý thành công.",
                    NotificationType.BNPL_STATUS,
                    Map.of("aggregateId", event.getAggregateId(), "eventType", eventType),
                    "BNPL_TXN:" + event.getId()
            );
        }
    }

    private String getTextField(JsonNode node, String fieldName) {
        JsonNode f = node.path(fieldName);
        return f.isMissingNode() || f.isNull() ? null : f.asText();
    }
}
