package com.wallet.modules.transaction.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Builder;

@Builder
public record TransferRequest(
        @NotNull String recipientPhone,
        @NotNull @Positive Long amount,
        String note
) {}
