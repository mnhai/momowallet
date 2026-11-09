package com.wallet.modules.savings.dto;

import com.wallet.modules.savings.DepositStatus;
import lombok.Builder;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

@Builder
public record TermDepositResponse(
        UUID id,
        UUID userId,
        UUID accountId,
        String productCode,
        Integer termDays,
        BigDecimal annualRate,
        BigDecimal earlyWithdrawRate,
        Long principalInitial,
        Long principalRemaining,
        Long interestPaidTotal,
        OffsetDateTime openedAt,
        LocalDate maturityDate,
        DepositStatus status,
        Long expectedInterest,
        Long interimInterestToday,
        String displayStatus,
        UUID openTransactionId,
        OffsetDateTime closedAt
) {
}
