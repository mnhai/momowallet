package com.wallet.modules.expense;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "spending_limit_alerts", uniqueConstraints = {
        @UniqueConstraint(name = "uq_limit_threshold", columnNames = {"limit_id", "threshold"})
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class SpendingLimitAlert {

    @Id
    private UUID id;

    @Column(name = "limit_id", nullable = false)
    private UUID limitId;

    @Column(nullable = false)
    private Integer threshold;

    @Column(name = "spent_at_trigger", nullable = false)
    private Long spentAtTrigger;

    @CreationTimestamp
    @Column(name = "triggered_at", nullable = false, updatable = false)
    private OffsetDateTime triggeredAt;
}
