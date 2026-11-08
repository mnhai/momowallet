package com.wallet.modules.transaction.dto;

import lombok.Builder;

@Builder
public record TopupPreviewResponse(
        Long amount,
        Long fee,
        Long totalAmount,
        String bankName,
        String accountNumberMasked
) {}
