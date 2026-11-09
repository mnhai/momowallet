package com.wallet.modules.savings.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record TailocWithdrawRequest(
        @NotNull(message = "Số tiền rút không được để trống")
        @Positive(message = "Số tiền rút phải lớn hơn 0")
        Long amount
) {
}
