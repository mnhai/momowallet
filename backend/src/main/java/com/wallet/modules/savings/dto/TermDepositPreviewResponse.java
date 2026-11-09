package com.wallet.modules.savings.dto;

import lombok.Builder;

import java.math.BigDecimal;
import java.time.LocalDate;

@Builder
public record TermDepositPreviewResponse(
        String productCode,
        String productName,
        Long amount,
        BigDecimal annualRate,
        BigDecimal earlyWithdrawRate,
        Integer termDays,
        LocalDate openDate,
        LocalDate maturityDate,
        Long expectedInterest
) {
}
