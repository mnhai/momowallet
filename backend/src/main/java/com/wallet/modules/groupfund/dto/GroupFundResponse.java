package com.wallet.modules.groupfund.dto;

import com.wallet.modules.groupfund.GroupRole;
import com.wallet.modules.groupfund.GroupStatus;

import java.time.OffsetDateTime;
import java.util.UUID;

public record GroupFundResponse(
        UUID id,
        String groupCode,
        String name,
        String description,
        String goalDescription,
        Long targetAmount,
        String contributionRuleText,
        Long minContribution,
        Long maxWithdrawPerTxn,
        UUID leaderUserId,
        String leaderName,
        String leaderPhone,
        UUID accountId,
        Long balance,
        GroupStatus status,
        int memberCount,
        GroupRole currentUserRole,
        OffsetDateTime createdAt,
        OffsetDateTime dissolvedAt
) {
}
