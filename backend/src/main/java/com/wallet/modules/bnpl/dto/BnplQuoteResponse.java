package com.wallet.modules.bnpl.dto;

import com.wallet.modules.bnpl.RepaymentMethod;
import lombok.Builder;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

@Builder
public record BnplQuoteResponse(
        UUID quoteId,
        RepaymentMethod method,
        Long requestedAmount,
        Long actualAmount,
        String debtsHash,
        OffsetDateTime expiresAt,
        List<BnplAllocationPreviewResponse> allocations
) {
}
