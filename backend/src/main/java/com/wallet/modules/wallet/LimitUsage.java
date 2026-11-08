package com.wallet.modules.wallet;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.OffsetDateTime;

@Entity
@Table(name = "limit_usage")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class LimitUsage {

    @EmbeddedId
    private LimitUsageId id;

    @Column(name = "amount_used", nullable = false)
    @Builder.Default
    private Long amountUsed = 0L;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
