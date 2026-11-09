package com.wallet.modules.savings;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "term_products")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TermProduct {

    @Id
    private UUID id;

    @Column(nullable = false, unique = true, length = 50)
    private String code;

    @Column(nullable = false, length = 100)
    private String name;

    @Column(name = "term_days", nullable = false)
    private Integer termDays;

    @Column(name = "annual_rate", nullable = false, precision = 7, scale = 5)
    private BigDecimal annualRate;

    @Column(name = "early_withdraw_rate", nullable = false, precision = 7, scale = 5)
    @Builder.Default
    private BigDecimal earlyWithdrawRate = new BigDecimal("0.00100");

    @Column(name = "min_amount", nullable = false)
    @Builder.Default
    private Long minAmount = 100000L;

    @Column(name = "max_amount", nullable = false)
    @Builder.Default
    private Long maxAmount = 500000000L;

    @Column(name = "is_active", nullable = false)
    @Builder.Default
    private boolean isActive = true;

    @Column(name = "sort_order", nullable = false)
    @Builder.Default
    private int sortOrder = 0;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
