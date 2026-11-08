package com.wallet.modules.transaction.dto;

import lombok.Builder;

@Builder
public record WithdrawalPreviewResponse(
        Long amount,
        Long fee,
        Long totalAmount,
        Long availableBalanceAfter,
        String bankName,
        String accountNumberMasked
) {}
