package com.wallet.modules.bnpl.dto;

import com.wallet.modules.bnpl.BnplDebtStatus;
import lombok.Builder;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

@Builder
public record BnplDebtResponse(
        UUID id,
        UUID profileId,
        UUID userId,
        Long originalAmount,
        Long remainingAmount,
        Long feeAmount,
        Long feePaid,
        Long totalRemaining,
        UUID transactionId,
        String serviceCode,
        String billingCycle,
        LocalDate dueDate,
        BnplDebtStatus status,
        boolean isOverdue,
        OffsetDateTime paidAt,
        OffsetDateTime createdAt
) {
}
