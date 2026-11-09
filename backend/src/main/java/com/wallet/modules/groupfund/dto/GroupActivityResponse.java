package com.wallet.modules.groupfund.dto;

import com.wallet.modules.groupfund.GroupEventType;

import java.time.OffsetDateTime;
import java.util.UUID;

public record GroupActivityResponse(
        Long id,
        UUID fundId,
        GroupEventType eventType,
        UUID actorUserId,
        String actorName,
        UUID targetUserId,
        String targetName,
        Long amount,
        UUID transactionId,
        String meta,
        OffsetDateTime createdAt
) {
}
