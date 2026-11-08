package com.wallet.modules.transaction.dto;

import lombok.Builder;

@Builder
public record TransferPreviewResponse(
        Long amount,
        Long fee,
        Long totalAmount,
        Long availableBalance,
        String receiverName,
        String recipientPhone
) {}
