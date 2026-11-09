package com.wallet.modules.bnpl.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.wallet.modules.bnpl.RepaymentMethod;
import jakarta.validation.constraints.NotNull;

@JsonIgnoreProperties(ignoreUnknown = true)
public record BnplQuoteRequest(
        @NotNull(message = "Phương thức thanh toán không được để trống")
        RepaymentMethod method,

        Long amount
) {
}
