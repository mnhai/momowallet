package com.wallet.modules.wallet;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.config.service.AppConfigService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.UUID;

@Service
public class LimitService {

    private static final ZoneId VIETNAM_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");
    private static final DateTimeFormatter DAILY_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd");
    private static final DateTimeFormatter MONTHLY_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM");

    private final LimitUsageRepository limitUsageRepository;
    private final AppConfigService appConfigService;

    public LimitService(LimitUsageRepository limitUsageRepository,
                        AppConfigService appConfigService) {
        this.limitUsageRepository = limitUsageRepository;
        this.appConfigService = appConfigService;
    }

    /**
     * Checks per-transaction limit, locks and checks daily and monthly limits,
     * and reserves (accumulates) the limit usage atomically.
     */
    @Transactional
    public void checkAndReserveLimit(UUID userId, String txnType, Long amount) {
        if (amount == null || amount <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền giao dịch không hợp lệ");
        }

        String normalizedTxnType = txnType != null ? txnType.trim().toUpperCase() : "TRANSFER";
        String typeLower = normalizedTxnType.toLowerCase();

        long perTxnLimit = appConfigService.getLong("txn." + typeLower + ".limit.per_txn", 20_000_000L);
        long dailyLimit = appConfigService.getLong("txn." + typeLower + ".limit.daily", 50_000_000L);
        long monthlyLimit = appConfigService.getLong("txn." + typeLower + ".limit.monthly", 200_000_000L);

        // 1. Per-transaction limit check
        if (amount > perTxnLimit) {
            throw new AppException(ErrorCode.LIMIT_PER_TXN_EXCEEDED);
        }

        LocalDate today = LocalDate.now(VIETNAM_ZONE);
        String dailyKey = today.format(DAILY_FORMATTER);
        String monthlyKey = today.format(MONTHLY_FORMATTER);

        // 2. Daily limit check with pessimistic lock
        LimitUsageId dailyId = LimitUsageId.builder()
                .userId(userId)
                .periodType(PeriodType.DAILY)
                .periodKey(dailyKey)
                .txnType(normalizedTxnType)
                .build();

        LimitUsage dailyUsage = limitUsageRepository.findByIdForUpdate(dailyId)
                .orElseGet(() -> LimitUsage.builder().id(dailyId).amountUsed(0L).build());

        if (dailyUsage.getAmountUsed() + amount > dailyLimit) {
            throw new AppException(ErrorCode.LIMIT_DAILY_EXCEEDED);
        }

        // 3. Monthly limit check with pessimistic lock
        LimitUsageId monthlyId = LimitUsageId.builder()
                .userId(userId)
                .periodType(PeriodType.MONTHLY)
                .periodKey(monthlyKey)
                .txnType(normalizedTxnType)
                .build();

        LimitUsage monthlyUsage = limitUsageRepository.findByIdForUpdate(monthlyId)
                .orElseGet(() -> LimitUsage.builder().id(monthlyId).amountUsed(0L).build());

        if (monthlyUsage.getAmountUsed() + amount > monthlyLimit) {
            throw new AppException(ErrorCode.LIMIT_MONTHLY_EXCEEDED);
        }

        // 4. Reserve limits
        dailyUsage.setAmountUsed(dailyUsage.getAmountUsed() + amount);
        limitUsageRepository.save(dailyUsage);

        monthlyUsage.setAmountUsed(monthlyUsage.getAmountUsed() + amount);
        limitUsageRepository.save(monthlyUsage);
    }
}
