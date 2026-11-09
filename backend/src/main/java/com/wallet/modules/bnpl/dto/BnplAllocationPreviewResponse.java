package com.wallet.modules.bnpl.dto;

import lombok.Builder;

import java.time.LocalDate;
import java.util.UUID;

@Builder
public record BnplAllocationPreviewResponse(
        UUID debtId,
        String serviceCode,
        LocalDate dueDate,
        Long principalPaid,
        Long feePaid,
        Long totalPaid
) {
}
