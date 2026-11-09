package com.wallet.modules.bnpl.dto;

import lombok.Builder;

import java.util.UUID;

@Builder
public record PaymentServiceResponse(
        UUID id,
        String code,
        String name,
        String category,
        String icon,
        boolean isActive,
        boolean bnplSupported
) {
}
