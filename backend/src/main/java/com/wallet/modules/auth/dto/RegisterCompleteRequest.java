package com.wallet.modules.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RegisterCompleteRequest {

    @NotNull(message = "Mã đăng ký không được để trống")
    private UUID registrationId;

    @NotBlank(message = "Mã thiết bị không được để trống")
    private String deviceId;

    private String platform;
    private String model;
}
