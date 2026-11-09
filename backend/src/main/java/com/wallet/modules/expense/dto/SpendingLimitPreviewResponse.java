package com.wallet.modules.expense.dto;

import com.wallet.modules.expense.LimitPeriodType;
import lombok.Builder;

import java.time.LocalDate;

@Builder
public record SpendingLimitPreviewResponse(
        Long amount,
        LimitPeriodType periodType,
        LocalDate startDate,
        LocalDate endDate,
        Long spentInPeriod,
        Long remainingAmount,
        Double percentage,
        Boolean isExceeded,
        Boolean isWarning
) {}
