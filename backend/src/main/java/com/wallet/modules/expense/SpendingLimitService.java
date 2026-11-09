package com.wallet.modules.expense;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.SpendingLimitPreviewRequest;
import com.wallet.modules.expense.dto.SpendingLimitPreviewResponse;
import com.wallet.modules.expense.dto.SpendingLimitRequest;
import com.wallet.modules.expense.dto.SpendingLimitResponse;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.*;

@Service
public class SpendingLimitService {

    private final SpendingLimitRepository spendingLimitRepository;
    private final SpendingLimitAlertRepository spendingLimitAlertRepository;
    private final ExpenseStatsService expenseStatsService;
    private final SpendingLimitEvaluator spendingLimitEvaluator;

    public SpendingLimitService(SpendingLimitRepository spendingLimitRepository,
                                SpendingLimitAlertRepository spendingLimitAlertRepository,
                                ExpenseStatsService expenseStatsService,
                                SpendingLimitEvaluator spendingLimitEvaluator) {
        this.spendingLimitRepository = spendingLimitRepository;
        this.spendingLimitAlertRepository = spendingLimitAlertRepository;
        this.expenseStatsService = expenseStatsService;
        this.spendingLimitEvaluator = spendingLimitEvaluator;
    }

    @Transactional(readOnly = true)
    public SpendingLimitPreviewResponse previewLimit(UUID userId, SpendingLimitPreviewRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.LIMIT_AMOUNT_INVALID, "Số tiền hạn mức phải lớn hơn 0");
        }
        if (req.periodType() == null) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Loại kỳ hạn mức không được để trống");
        }

        LocalDate[] dates = resolveDates(req.periodType(), req.startDate(), req.endDate());
        LocalDate startDate = dates[0];
        LocalDate endDate = dates[1];

        validateDates(startDate, endDate);

        long spent = expenseStatsService.calculateExpenseInPeriod(userId, startDate, endDate);
        long remaining = Math.max(0, req.amount() - spent);
        double percentage = req.amount() > 0 ? (double) Math.round((spent * 100.0 / req.amount()) * 100.0) / 100.0 : 0.0;
        boolean isExceeded = spent >= req.amount();
        boolean isWarning = spent * 100 >= 80 * req.amount();

        return SpendingLimitPreviewResponse.builder()
                .amount(req.amount())
                .periodType(req.periodType())
                .startDate(startDate)
                .endDate(endDate)
                .spentInPeriod(spent)
                .remainingAmount(remaining)
                .percentage(percentage)
                .isExceeded(isExceeded)
                .isWarning(isWarning)
                .build();
    }

    @Transactional
    public SpendingLimitResponse createLimit(UUID userId, SpendingLimitRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.LIMIT_AMOUNT_INVALID, "Số tiền hạn mức phải lớn hơn 0");
        }
        if (req.periodType() == null) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Loại kỳ hạn mức không được để trống");
        }

        LocalDate[] dates = resolveDates(req.periodType(), req.startDate(), req.endDate());
        LocalDate startDate = dates[0];
        LocalDate endDate = dates[1];

        validateDates(startDate, endDate);

        long spent = expenseStatsService.calculateExpenseInPeriod(userId, startDate, endDate);

        // Check if limit is below spent
        if (req.amount() < spent && !Boolean.TRUE.equals(req.acknowledgeBelowSpent())) {
            throw new AppException(ErrorCode.LIMIT_BELOW_SPENT,
                    "Hạn mức mới nhỏ hơn số tiền đã chi tiêu trong kỳ",
                    Map.of("spentInPeriod", spent, "amount", req.amount()));
        }

        // Cancel previous active limit for same period if exists
        spendingLimitRepository.findActiveLimitForSamePeriod(userId, req.periodType(), startDate, endDate)
                .ifPresent(oldLimit -> {
                    oldLimit.setStatus(SpendingLimitStatus.CANCELLED);
                    spendingLimitRepository.save(oldLimit);
                });

        SpendingLimit limit = SpendingLimit.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .amount(req.amount())
                .periodType(req.periodType())
                .startDate(startDate)
                .endDate(endDate)
                .status(SpendingLimitStatus.ACTIVE)
                .build();

        limit = spendingLimitRepository.save(limit);

        // Trigger evaluation immediately
        spendingLimitEvaluator.evaluateLimitsForUser(userId);

        return toResponse(limit, spent);
    }

    @Transactional(readOnly = true)
    public List<SpendingLimitResponse> getUserLimits(UUID userId) {
        List<SpendingLimit> limits = spendingLimitRepository.findAllByUserIdOrderByCreatedAtDesc(userId);
        return limits.stream().map(l -> {
            long spent = expenseStatsService.calculateExpenseInPeriod(userId, l.getStartDate(), l.getEndDate());
            return toResponse(l, spent);
        }).toList();
    }

    @Transactional(readOnly = true)
    public SpendingLimitResponse getLimitById(UUID userId, UUID id) {
        SpendingLimit limit = spendingLimitRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SPENDING_LIMIT_NOT_FOUND));
        long spent = expenseStatsService.calculateExpenseInPeriod(userId, limit.getStartDate(), limit.getEndDate());
        return toResponse(limit, spent);
    }

    @Transactional
    public SpendingLimitResponse updateLimit(UUID userId, UUID id, SpendingLimitRequest req) {
        SpendingLimit limit = spendingLimitRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SPENDING_LIMIT_NOT_FOUND));

        if (limit.getStatus() != SpendingLimitStatus.ACTIVE) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Không thể chỉnh sửa hạn mức không còn hoạt động");
        }

        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.LIMIT_AMOUNT_INVALID, "Số tiền hạn mức phải lớn hơn 0");
        }

        LocalDate startDate = limit.getStartDate();
        LocalDate endDate = req.endDate() != null ? req.endDate() : limit.getEndDate();

        if (req.endDate() != null) {
            validateDates(startDate, endDate);
            limit.setEndDate(endDate);
        }

        long spent = expenseStatsService.calculateExpenseInPeriod(userId, startDate, endDate);

        if (req.amount() < spent && !Boolean.TRUE.equals(req.acknowledgeBelowSpent())) {
            throw new AppException(ErrorCode.LIMIT_BELOW_SPENT,
                    "Hạn mức mới nhỏ hơn số tiền đã chi tiêu trong kỳ",
                    Map.of("spentInPeriod", spent, "amount", req.amount()));
        }

        limit.setAmount(req.amount());
        limit = spendingLimitRepository.save(limit);

        // Trigger evaluation
        spendingLimitEvaluator.evaluateLimitsForUser(userId);

        return toResponse(limit, spent);
    }

    @Transactional
    public void deleteLimit(UUID userId, UUID id) {
        SpendingLimit limit = spendingLimitRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SPENDING_LIMIT_NOT_FOUND));

        limit.setStatus(SpendingLimitStatus.CANCELLED);
        spendingLimitRepository.save(limit);
    }

    private SpendingLimitResponse toResponse(SpendingLimit limit, long spent) {
        long remaining = Math.max(0, limit.getAmount() - spent);
        double percentage = limit.getAmount() > 0 ? (double) Math.round((spent * 100.0 / limit.getAmount()) * 100.0) / 100.0 : 0.0;

        List<Integer> alerts = spendingLimitAlertRepository.findAllByLimitIdOrderByThresholdAsc(limit.getId())
                .stream().map(SpendingLimitAlert::getThreshold).toList();

        return SpendingLimitResponse.builder()
                .id(limit.getId())
                .amount(limit.getAmount())
                .periodType(limit.getPeriodType())
                .startDate(limit.getStartDate())
                .endDate(limit.getEndDate())
                .status(limit.getStatus())
                .spentInPeriod(spent)
                .remainingAmount(remaining)
                .percentage(percentage)
                .alerts(alerts)
                .createdAt(limit.getCreatedAt())
                .updatedAt(limit.getUpdatedAt())
                .build();
    }

    private LocalDate[] resolveDates(LimitPeriodType periodType, LocalDate reqStart, LocalDate reqEnd) {
        LocalDate today = LocalDate.now(ExpenseStatsService.VN_ZONE);
        return switch (periodType) {
            case WEEK -> new LocalDate[]{
                    today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)),
                    today.with(TemporalAdjusters.nextOrSame(DayOfWeek.SUNDAY))
            };
            case MONTH -> new LocalDate[]{
                    today.withDayOfMonth(1),
                    today.with(TemporalAdjusters.lastDayOfMonth())
            };
            case CUSTOM -> {
                if (reqStart == null || reqEnd == null) {
                    throw new AppException(ErrorCode.VALIDATION_ERROR, "Kỳ tùy chỉnh yêu cầu cung cấp cả ngày bắt đầu và kết thúc");
                }
                yield new LocalDate[]{reqStart, reqEnd};
            }
        };
    }

    private void validateDates(LocalDate startDate, LocalDate endDate) {
        LocalDate today = LocalDate.now(ExpenseStatsService.VN_ZONE);
        if (startDate.isAfter(endDate)) {
            throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Ngày bắt đầu phải trước hoặc bằng ngày kết thúc");
        }
        if (endDate.isBefore(today)) {
            throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Ngày kết thúc không được ở trong quá khứ");
        }
        if (ChronoUnit.DAYS.between(startDate, endDate) > 366) {
            throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Kỳ hạn mức không được vượt quá 366 ngày");
        }
    }
}
