package com.wallet.modules.savings.dto;

import lombok.Builder;

import java.time.OffsetDateTime;
import java.util.UUID;

@Builder
public record TermDepositSettleResponse(
        UUID transactionId,
        String transactionCode,
        UUID depositId,
        Long principalSettled,
        Long interestPaid,
        Long totalPayout,
        Long principalRemainingAfter,
        String status,
        OffsetDateTime completedAt
) {
}
