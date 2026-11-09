package com.wallet.modules.bnpl.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.util.Map;

@JsonIgnoreProperties(ignoreUnknown = true)
public record BnplPayServiceRequest(
        @NotBlank(message = "Mã dịch vụ không được để trống")
        String serviceCode,

        @NotNull(message = "Số tiền thanh toán không được để trống")
        @Min(value = 1, message = "Số tiền thanh toán phải lớn hơn 0")
        Long amount,

        Map<String, Object> serviceDetails
) {
}
