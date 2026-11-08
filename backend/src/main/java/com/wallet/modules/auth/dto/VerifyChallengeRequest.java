package com.wallet.modules.auth.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class VerifyChallengeRequest {

    @NotBlank(message = "Phương thức xác thực không được để trống")
    private String method; // OTP, PIN, PASSWORD, BIOMETRIC

    @NotBlank(message = "Mã xác thực không được để trống")
    private String code;

    private String bindingHash;
}
