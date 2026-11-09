package com.wallet.modules.expense.dto;

import com.wallet.modules.expense.LimitPeriodType;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.time.LocalDate;

public record SpendingLimitRequest(
        @NotNull(message = "Số tiền hạn mức không được để trống")
        @Positive(message = "Số tiền hạn mức phải lớn hơn 0")
        Long amount,

        @NotNull(message = "Loại kỳ hạn mức không được để trống")
        LimitPeriodType periodType,

        LocalDate startDate,
        LocalDate endDate,
        Boolean acknowledgeBelowSpent
) {}
