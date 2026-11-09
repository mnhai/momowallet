package com.wallet.modules.expense;

import com.wallet.common.outbox.OutboxPublisher;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.*;

@Service
public class SpendingLimitEvaluator {

    private static final Logger log = LoggerFactory.getLogger(SpendingLimitEvaluator.class);

    private final SpendingLimitRepository spendingLimitRepository;
    private final SpendingLimitAlertRepository spendingLimitAlertRepository;
    private final ExpenseStatsService expenseStatsService;
    private final OutboxPublisher outboxPublisher;

    public SpendingLimitEvaluator(SpendingLimitRepository spendingLimitRepository,
                                  SpendingLimitAlertRepository spendingLimitAlertRepository,
                                  ExpenseStatsService expenseStatsService,
                                  OutboxPublisher outboxPublisher) {
        this.spendingLimitRepository = spendingLimitRepository;
        this.spendingLimitAlertRepository = spendingLimitAlertRepository;
        this.expenseStatsService = expenseStatsService;
        this.outboxPublisher = outboxPublisher;
    }

    @Transactional
    public List<SpendingLimitAlert> evaluateLimitsForUser(UUID userId) {
        if (userId == null) return Collections.emptyList();

        LocalDate today = LocalDate.now(ExpenseStatsService.VN_ZONE);
        List<SpendingLimit> activeLimits = spendingLimitRepository.findActiveLimitsOnDate(
                userId, today, SpendingLimitStatus.ACTIVE);

        List<SpendingLimitAlert> newlyInsertedAlerts = new ArrayList<>();

        for (SpendingLimit limit : activeLimits) {
            long spent = expenseStatsService.calculateExpenseInPeriod(userId, limit.getStartDate(), limit.getEndDate());
            Integer highestTriggeredThreshold = null;

            // Check thresholds 80 and 100 ascending
            for (int threshold : new int[]{80, 100}) {
                // spent * 100 >= threshold * limit.amount (integer math, no floating point)
                if (spent * 100 >= (long) threshold * limit.getAmount()) {
                    // Check if already alerted
                    Optional<SpendingLimitAlert> existing = spendingLimitAlertRepository
                            .findByLimitIdAndThreshold(limit.getId(), threshold);

                    if (existing.isEmpty()) {
                        SpendingLimitAlert alert = SpendingLimitAlert.builder()
                                .id(UUID.randomUUID())
                                .limitId(limit.getId())
                                .threshold(threshold)
                                .spentAtTrigger(spent)
                                .triggeredAt(OffsetDateTime.now())
                                .build();
                        try {
                            alert = spendingLimitAlertRepository.saveAndFlush(alert);
                            newlyInsertedAlerts.add(alert);
                            highestTriggeredThreshold = threshold;
                            log.info("Triggered spending limit alert: limitId={}, threshold={}%, spent={}, limitAmount={}",
                                    limit.getId(), threshold, spent, limit.getAmount());
                        } catch (DataIntegrityViolationException e) {
                            // Unique constraint protected duplicate alert
                            log.debug("Spending limit alert already exists for limitId={}, threshold={}", limit.getId(), threshold);
                        }
                    }
                }
            }

            // Gửi MỘT thông báo cho ngưỡng cao nhất vừa chạm (dedupe_key = SPENDING_LIMIT_<t>:<limit.id>)
            if (highestTriggeredThreshold != null) {
                Map<String, Object> alertPayload = Map.of(
                        "limitId", limit.getId(),
                        "userId", userId,
                        "threshold", highestTriggeredThreshold,
                        "spent", spent,
                        "limitAmount", limit.getAmount(),
                        "dedupeKey", "SPENDING_LIMIT_" + highestTriggeredThreshold + ":" + limit.getId()
                );
                outboxPublisher.publish("SPENDING_LIMIT_ALERT", "SPENDING_LIMIT", limit.getId().toString(), alertPayload);
            }
        }

        return newlyInsertedAlerts;
    }
}
