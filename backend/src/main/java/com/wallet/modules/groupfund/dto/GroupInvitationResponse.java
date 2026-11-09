package com.wallet.modules.groupfund.dto;

import com.wallet.modules.groupfund.InvitationStatus;

import java.time.OffsetDateTime;
import java.util.UUID;

public record GroupInvitationResponse(
        UUID id,
        UUID fundId,
        String fundName,
        String groupCode,
        UUID inviterUserId,
        String inviterName,
        String inviteePhone,
        InvitationStatus status,
        OffsetDateTime expiresAt,
        OffsetDateTime createdAt
) {
}
