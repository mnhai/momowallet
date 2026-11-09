package com.wallet.modules.automation;

import com.wallet.modules.bnpl.BnplDebt;
import com.wallet.modules.bnpl.BnplDebtRepository;
import com.wallet.modules.bnpl.BnplDebtStatus;
import com.wallet.modules.notification.NotificationService;
import com.wallet.modules.notification.NotificationType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class BnplDebtReminderScheduler {

    private static final Logger log = LoggerFactory.getLogger(BnplDebtReminderScheduler.class);

    private final BnplDebtRepository bnplDebtRepository;
    private final NotificationService notificationService;

    public BnplDebtReminderScheduler(BnplDebtRepository bnplDebtRepository,
                                    NotificationService notificationService) {
        this.bnplDebtRepository = bnplDebtRepository;
        this.notificationService = notificationService;
    }

    @Scheduled(cron = "0 0 8 * * *") // Daily at 08:00 AM
    public void scheduledDailyReminder() {
        log.info("Running scheduled BNPL debt reminder job...");
        runReminderJob(LocalDate.now());
    }

    @Transactional
    public int runReminderJob(LocalDate today) {
        if (today == null) {
            today = LocalDate.now();
        }

        int sentCount = 0;

        // 1. D-3 Reminder (due_date = today + 3)
        LocalDate d3Date = today.plusDays(3);
        List<BnplDebt> d3Debts = bnplDebtRepository.findByDueDateAndStatus(d3Date, BnplDebtStatus.ACTIVE);
        for (BnplDebt debt : d3Debts) {
            String dedupeKey = "BNPL_REMINDER_D3:" + debt.getId() + ":" + debt.getDueDate();
            Map<String, Object> data = new HashMap<>();
            data.put("debtId", debt.getId());
            data.put("amount", debt.getRemainingAmount());
            data.put("dueDate", debt.getDueDate().toString());

            notificationService.createNotification(
                    debt.getUserId(),
                    "Nhắc nợ Ví trả sau (Còn 3 ngày)",
                    String.format("Khoản nợ %d VND của bạn sẽ đến hạn vào ngày %s. Vui lòng thanh toán đúng hạn.",
                            debt.getRemainingAmount(), debt.getDueDate()),
                    NotificationType.BNPL_REMINDER_D3,
                    data,
                    dedupeKey
            );
            sentCount++;
        }

        // 2. D-0 Reminder (due_date = today)
        List<BnplDebt> d0Debts = bnplDebtRepository.findByDueDateAndStatus(today, BnplDebtStatus.ACTIVE);
        for (BnplDebt debt : d0Debts) {
            String dedupeKey = "BNPL_REMINDER_D0:" + debt.getId() + ":" + today;
            Map<String, Object> data = new HashMap<>();
            data.put("debtId", debt.getId());
            data.put("amount", debt.getRemainingAmount());
            data.put("dueDate", today.toString());

            notificationService.createNotification(
                    debt.getUserId(),
                    "Khoản nợ Ví trả sau đến hạn hôm nay",
                    String.format("Hôm nay là hạn cuối thanh toán khoản nợ %d VND. Vui lòng thanh toán để tránh bị hạn chế tài khoản.",
                            debt.getRemainingAmount()),
                    NotificationType.BNPL_REMINDER_D0,
                    data,
                    dedupeKey
            );
            sentCount++;
        }

        // 3. Daily Overdue Reminder (due_date < today and status != PAID)
        List<BnplDebt> overdueDebts = bnplDebtRepository.findByDueDateBeforeAndStatusNot(today, BnplDebtStatus.PAID);
        for (BnplDebt debt : overdueDebts) {
            String dedupeKey = "BNPL_OVERDUE_DAILY:" + debt.getId() + ":" + today;
            Map<String, Object> data = new HashMap<>();
            data.put("debtId", debt.getId());
            data.put("amount", debt.getRemainingAmount());
            data.put("dueDate", debt.getDueDate().toString());

            notificationService.createNotification(
                    debt.getUserId(),
                    "Khoản nợ Ví trả sau đã quá hạn",
                    String.format("Khoản nợ %d VND đã quá hạn từ ngày %s. Vui lòng thanh toán ngay để mở lại chức năng chi tiêu.",
                            debt.getRemainingAmount(), debt.getDueDate()),
                    NotificationType.BNPL_OVERDUE_DAILY,
                    data,
                    dedupeKey
            );
            sentCount++;
        }

        log.info("BnplDebtReminderScheduler completed for date {}. Processed {} reminders.", today, sentCount);
        return sentCount;
    }
}
