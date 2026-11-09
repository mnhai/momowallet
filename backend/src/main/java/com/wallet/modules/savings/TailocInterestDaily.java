package com.wallet.modules.savings;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "tailoc_interest_daily", uniqueConstraints = {
        @UniqueConstraint(name = "uq_tailoc_daily_accrual", columnNames = {"tailoc_account_id", "accrual_date"})
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TailocInterestDaily {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "tailoc_account_id", nullable = false)
    private UUID tailocAccountId;

    @Column(name = "accrual_date", nullable = false)
    private LocalDate accrualDate;

    @Column(name = "eligible_balance", nullable = false)
    private Long eligibleBalance;

    @Column(name = "annual_rate", nullable = false, precision = 7, scale = 5)
    private BigDecimal annualRate;

    @Column(nullable = false, precision = 20, scale = 6)
    private BigDecimal interest;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private InterestStatus status = InterestStatus.ACCRUED;

    @Column(name = "credited_month", length = 7)
    private String creditedMonth;

    @Column(name = "credit_transaction_id")
    private UUID creditTransactionId;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;
}
