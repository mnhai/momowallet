package com.wallet.modules.wallet;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "transactions")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Transaction {

    @Id
    private UUID id;

    @Column(nullable = false, unique = true, length = 32)
    private String code;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private TransactionType type;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private TransactionStatus status;

    @Column(nullable = false)
    private Long amount;

    @Column(nullable = false)
    @Builder.Default
    private Long fee = 0L;

    @Column(name = "initiator_user_id")
    private UUID initiatorUserId;

    @Column(name = "counterparty_user_id")
    private UUID counterpartyUserId;

    @Column(name = "bank_link_id")
    private UUID bankLinkId;

    @Column(name = "note", length = 255)
    private String note;

    @Column(name = "external_ref", length = 100)
    private String externalRef;

    @Column(name = "idempotency_key", length = 120)
    private String idempotencyKey;

    @Column(name = "request_hash", length = 64)
    private String requestHash;

    @Column(name = "failure_reason", length = 255)
    private String failureReason;

    @Column(name = "pending_since")
    private OffsetDateTime pendingSince;

    @Column(name = "completed_at")
    private OffsetDateTime completedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;
}
