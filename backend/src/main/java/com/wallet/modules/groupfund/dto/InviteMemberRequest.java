package com.wallet.modules.groupfund.dto;

import jakarta.validation.constraints.NotBlank;

public record InviteMemberRequest(
        @NotBlank(message = "Số điện thoại không được để trống")
        String phone
) {
}
