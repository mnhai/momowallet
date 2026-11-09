package com.wallet.modules.savings.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record TailocDepositRequest(
        @NotNull(message = "Số tiền nạp không được để trống")
        @Positive(message = "Số tiền nạp phải lớn hơn 0")
        Long amount
) {
}
