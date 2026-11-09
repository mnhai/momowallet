package com.wallet.modules.groupfund;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "group_funds")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class GroupFund {

    @Id
    private UUID id;

    @Column(name = "group_code", nullable = false, unique = true, length = 10)
    private String groupCode;

    @Column(nullable = false, length = 60)
    private String name;

    @Column(length = 500)
    private String description;

    @Column(name = "goal_description", length = 500)
    private String goalDescription;

    @Column(name = "target_amount")
    private Long targetAmount;

    @Column(name = "contribution_rule_text", length = 500)
    private String contributionRuleText;

    @Column(name = "min_contribution")
    private Long minContribution;

    @Column(name = "max_withdraw_per_txn")
    private Long maxWithdrawPerTxn;

    @Column(name = "leader_user_id", nullable = false)
    private UUID leaderUserId;

    @Column(name = "account_id", nullable = false)
    private UUID accountId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private GroupStatus status = GroupStatus.ACTIVE;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;

    @Column(name = "dissolved_at")
    private OffsetDateTime dissolvedAt;
}
