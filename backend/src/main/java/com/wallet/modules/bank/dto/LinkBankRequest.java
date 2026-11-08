package com.wallet.modules.bank.dto;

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
public class LinkBankRequest {

    @NotNull(message = "ID phiên xác thực không được để trống")
    private UUID verificationId;
}
