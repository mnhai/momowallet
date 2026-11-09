package com.wallet.modules.savings.dto;

import lombok.Builder;

import java.math.BigDecimal;
import java.util.UUID;

@Builder
public record TermDepositSettlePreviewResponse(
        UUID depositId,
        Long principalRemaining,
        Long settleAmount,
        boolean isEarly,
        BigDecimal appliedRate,
        Long daysElapsed,
        Long interest,
        Long payout,
        Long remainingAfter,
        String warning
) {
}
