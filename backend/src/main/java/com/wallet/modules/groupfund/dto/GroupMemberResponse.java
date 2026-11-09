package com.wallet.modules.groupfund.dto;

import com.wallet.modules.groupfund.GroupRole;
import com.wallet.modules.groupfund.MemberStatus;

import java.time.OffsetDateTime;
import java.util.UUID;

public record GroupMemberResponse(
        UUID id,
        UUID userId,
        String fullName,
        String phone,
        GroupRole role,
        MemberStatus status,
        OffsetDateTime joinedAt
) {
}
