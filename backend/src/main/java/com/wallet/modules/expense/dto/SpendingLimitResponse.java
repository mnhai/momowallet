package com.wallet.modules.expense.dto;

import com.wallet.modules.expense.LimitPeriodType;
import com.wallet.modules.expense.SpendingLimitStatus;
import lombok.Builder;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

@Builder
public record SpendingLimitResponse(
        UUID id,
        Long amount,
        LimitPeriodType periodType,
        LocalDate startDate,
        LocalDate endDate,
        SpendingLimitStatus status,
        Long spentInPeriod,
        Long remainingAmount,
        Double percentage,
        List<Integer> alerts,
        OffsetDateTime createdAt,
        OffsetDateTime updatedAt
) {}
