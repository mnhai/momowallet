package com.wallet.modules.savings.dto;

import com.wallet.modules.savings.TermProduct;
import lombok.Builder;

import java.math.BigDecimal;
import java.util.UUID;

@Builder
public record TermProductResponse(
        UUID id,
        String code,
        String name,
        Integer termDays,
        BigDecimal annualRate,
        BigDecimal earlyWithdrawRate,
        Long minAmount,
        Long maxAmount,
        int sortOrder
) {
    public static TermProductResponse from(TermProduct product) {
        return TermProductResponse.builder()
                .id(product.getId())
                .code(product.getCode())
                .name(product.getName())
                .termDays(product.getTermDays())
                .annualRate(product.getAnnualRate())
                .earlyWithdrawRate(product.getEarlyWithdrawRate())
                .minAmount(product.getMinAmount())
                .maxAmount(product.getMaxAmount())
                .sortOrder(product.getSortOrder())
                .build();
    }
}
