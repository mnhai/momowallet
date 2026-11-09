package com.wallet.modules.savings.dto;

import com.wallet.modules.savings.TailocStatus;
import lombok.Builder;

import java.math.BigDecimal;
import java.util.UUID;

@Builder
public record TailocOverviewResponse(
        UUID tailocAccountId,
        UUID accountId,
        Long balance,
        BigDecimal annualRate,
        BigDecimal accruedInterestUncredited,
        BigDecimal totalInterestCredited,
        Long estimatedTodayInterest,
        TailocStatus status
) {
}
