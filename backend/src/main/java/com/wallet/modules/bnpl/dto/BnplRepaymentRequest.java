package com.wallet.modules.bnpl.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.constraints.NotNull;

import java.util.UUID;

@JsonIgnoreProperties(ignoreUnknown = true)
public record BnplRepaymentRequest(
        @NotNull(message = "Mã báo giá thanh toán không được để trống")
        UUID quoteId,

        String pin
) {
}
