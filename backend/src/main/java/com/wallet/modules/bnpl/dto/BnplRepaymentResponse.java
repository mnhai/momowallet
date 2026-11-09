package com.wallet.modules.bnpl.dto;

import com.wallet.modules.bnpl.BnplProfileStatus;
import lombok.Builder;

import java.util.List;
import java.util.UUID;

@Builder
public record BnplRepaymentResponse(
        UUID repaymentId,
        UUID quoteId,
        Long amount,
        Long restoredAvailableLimit,
        BnplProfileStatus profileStatus,
        List<BnplAllocationPreviewResponse> allocations
) {
}
