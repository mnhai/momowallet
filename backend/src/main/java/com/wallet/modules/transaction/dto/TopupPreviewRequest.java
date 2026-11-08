package com.wallet.modules.transaction.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Builder;
import java.util.UUID;

@Builder
public record TopupPreviewRequest(
        @NotNull UUID bankLinkId,
        @NotNull @Positive Long amount
) {}
