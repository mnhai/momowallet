package com.wallet.modules.savings.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record TermDepositPreviewRequest(
        @NotBlank(message = "Mã gói tiết kiệm không được để trống")
        String productCode,

        @NotNull(message = "Số tiền gửi không được để trống")
        @Positive(message = "Số tiền gửi phải lớn hơn 0")
        Long amount
) {
}
