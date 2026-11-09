package com.wallet.modules.automation;

import com.wallet.modules.bnpl.*;
import com.wallet.modules.notification.NotificationService;
import com.wallet.modules.notification.NotificationType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class BnplOverdueRestrictionScheduler {

    private static final Logger log = LoggerFactory.getLogger(BnplOverdueRestrictionScheduler.class);

    private final BnplDebtRepository bnplDebtRepository;
    private final BnplProfileRepository bnplProfileRepository;
    private final NotificationService notificationService;

    public BnplOverdueRestrictionScheduler(BnplDebtRepository bnplDebtRepository,
                                           BnplProfileRepository bnplProfileRepository,
                                           NotificationService notificationService) {
        this.bnplDebtRepository = bnplDebtRepository;
        this.bnplProfileRepository = bnplProfileRepository;
        this.notificationService = notificationService;
    }

    @Scheduled(cron = "0 5 0 * * *") // Daily at 00:05 AM
    public void scheduledDailyRestriction() {
        log.info("Running scheduled BNPL overdue restriction job...");
        runOverdueRestrictionJob(LocalDate.now());
    }

    @Transactional
    public int runOverdueRestrictionJob(LocalDate today) {
        if (today == null) {
            today = LocalDate.now();
        }

        // 1. Find all debts overdue
        List<BnplDebt> overdueDebts = bnplDebtRepository.findByDueDateBeforeAndStatusNot(today, BnplDebtStatus.PAID);
        Set<UUID> userIdsToRestrict = new HashSet<>();

        for (BnplDebt debt : overdueDebts) {
            boolean updated = false;
            if (debt.getStatus() != BnplDebtStatus.OVERDUE) {
                debt.setStatus(BnplDebtStatus.OVERDUE);
                updated = true;
            }
            if (!debt.isOverdue()) {
                debt.setOverdue(true);
                updated = true;
            }
            // BR-34: No late penalty fee
            if (debt.getFeeAmount() == null || debt.getFeeAmount() != 0L) {
                debt.setFeeAmount(0L);
                updated = true;
            }

            if (updated) {
                bnplDebtRepository.save(debt);
            }

            userIdsToRestrict.add(debt.getUserId());
        }

        int restrictedProfilesCount = 0;

        // 2. Restrict profiles of users with overdue debts (SYS-04, BR-35)
        for (UUID userId : userIdsToRestrict) {
            BnplProfile profile = bnplProfileRepository.findByUserId(userId).orElse(null);
            if (profile != null && profile.getStatus() == BnplProfileStatus.ACTIVE) {
                profile.setStatus(BnplProfileStatus.RESTRICTED);
                profile.setRestrictedSince(OffsetDateTime.now());
                bnplProfileRepository.save(profile);
                restrictedProfilesCount++;

                // Send notification to user
                String dedupeKey = "BNPL_RESTRICTED:" + profile.getId() + ":" + today;
                Map<String, Object> data = new HashMap<>();
                data.put("profileId", profile.getId());
                data.put("status", BnplProfileStatus.RESTRICTED.name());
                data.put("restrictedSince", profile.getRestrictedSince().toString());

                notificationService.createNotification(
                        userId,
                        "Tài khoản Ví trả sau bị tạm khóa",
                        "Ví trả sau của bạn đã bị tạm khóa chức năng chi tiêu do có khoản nợ quá hạn. Vui lòng thanh toán toàn bộ nợ quá hạn để mở lại dịch vụ.",
                        NotificationType.BNPL_STATUS,
                        data,
                        dedupeKey
                );
            }
        }

        log.info("BnplOverdueRestrictionScheduler completed for {}. Debts marked overdue: {}, Profiles restricted: {}",
                today, overdueDebts.size(), restrictedProfilesCount);
        return restrictedProfilesCount;
    }
}
