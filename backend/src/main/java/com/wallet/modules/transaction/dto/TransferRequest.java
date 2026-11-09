package com.wallet.modules.transaction.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Builder;

import java.util.UUID;

@Builder
public record TransferRequest(
        @NotNull String recipientPhone,
        @NotNull @Positive Long amount,
        String note,
        UUID categoryId
) {
    public TransferRequest(String recipientPhone, Long amount, String note) {
        this(recipientPhone, amount, note, null);
    }
}
