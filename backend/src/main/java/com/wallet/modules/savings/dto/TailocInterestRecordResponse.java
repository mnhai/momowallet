package com.wallet.modules.savings.dto;

import com.wallet.modules.savings.InterestStatus;
import com.wallet.modules.savings.TailocInterestDaily;
import lombok.Builder;

import java.math.BigDecimal;
import java.time.LocalDate;

@Builder
public record TailocInterestRecordResponse(
        Long id,
        LocalDate accrualDate,
        Long eligibleBalance,
        BigDecimal annualRate,
        BigDecimal interest,
        InterestStatus status,
        String creditedMonth
) {
    public static TailocInterestRecordResponse from(TailocInterestDaily entity) {
        return TailocInterestRecordResponse.builder()
                .id(entity.getId())
                .accrualDate(entity.getAccrualDate())
                .eligibleBalance(entity.getEligibleBalance())
                .annualRate(entity.getAnnualRate())
                .interest(entity.getInterest())
                .status(entity.getStatus())
                .creditedMonth(entity.getCreditedMonth())
                .build();
    }
}
