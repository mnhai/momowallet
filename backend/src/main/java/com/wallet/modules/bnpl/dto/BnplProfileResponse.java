package com.wallet.modules.bnpl.dto;

import com.wallet.modules.bnpl.BnplProfileStatus;
import lombok.Builder;

import java.time.OffsetDateTime;
import java.util.UUID;

@Builder
public record BnplProfileResponse(
        UUID id,
        UUID userId,
        Long creditLimit,
        Long availableLimit,
        Long usedLimit,
        BnplProfileStatus status,
        Integer billingDay,
        Integer dueDay,
        String termsVersion,
        OffsetDateTime termsAcceptedAt,
        OffsetDateTime restrictedSince
) {
}
