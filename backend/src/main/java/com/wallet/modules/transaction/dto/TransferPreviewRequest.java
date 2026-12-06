package com.wallet.modules.transaction.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Builder;

@Builder
public record TransferPreviewRequest(
        @NotNull String recipientPhone,
        @NotNull @Positive Long amount,
        String fundingSource
) {
    public TransferPreviewRequest(String recipientPhone, Long amount) {
        this(recipientPhone, amount, null);
    }
}
