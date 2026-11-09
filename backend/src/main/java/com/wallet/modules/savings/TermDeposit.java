package com.wallet.modules.savings;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "term_deposits")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TermDeposit {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "account_id", nullable = false)
    private UUID accountId;

    @Column(name = "product_code", nullable = false, length = 50)
    private String productCode;

    @Column(name = "term_days", nullable = false)
    private Integer termDays;

    @Column(name = "annual_rate", nullable = false, precision = 7, scale = 5)
    private BigDecimal annualRate;

    @Column(name = "early_withdraw_rate", nullable = false, precision = 7, scale = 5)
    private BigDecimal earlyWithdrawRate;

    @Column(name = "principal_initial", nullable = false)
    private Long principalInitial;

    @Column(name = "principal_remaining", nullable = false)
    private Long principalRemaining;

    @Column(name = "interest_paid_total", nullable = false)
    @Builder.Default
    private Long interestPaidTotal = 0L;

    @Column(name = "opened_at", nullable = false)
    private OffsetDateTime openedAt;

    @Column(name = "maturity_date", nullable = false)
    private LocalDate maturityDate;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private DepositStatus status = DepositStatus.ACTIVE;

    @Column(name = "open_transaction_id")
    private UUID openTransactionId;

    @Column(name = "closed_at")
    private OffsetDateTime closedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
