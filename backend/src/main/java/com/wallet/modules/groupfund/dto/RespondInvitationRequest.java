package com.wallet.modules.groupfund.dto;

import jakarta.validation.constraints.NotNull;

public record RespondInvitationRequest(
        @NotNull(message = "Trường accept là bắt buộc")
        Boolean accept
) {
}
