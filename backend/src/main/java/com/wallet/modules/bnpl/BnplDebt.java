package com.wallet.modules.bnpl;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "bnpl_debts")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class BnplDebt {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "profile_id", nullable = false)
    private UUID profileId;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "original_amount", nullable = false)
    private Long originalAmount;

    @Column(name = "remaining_amount", nullable = false)
    private Long remainingAmount;

    @Column(name = "fee_amount", nullable = false)
    @Builder.Default
    private Long feeAmount = 0L;

    @Column(name = "fee_paid", nullable = false)
    @Builder.Default
    private Long feePaid = 0L;

    @Column(name = "transaction_id")
    private UUID transactionId;

    @Column(name = "service_code", length = 64)
    private String serviceCode;

    @Column(name = "billing_cycle", length = 32)
    private String billingCycle;

    @Column(name = "due_date", nullable = false)
    private LocalDate dueDate;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    @Builder.Default
    private BnplDebtStatus status = BnplDebtStatus.ACTIVE;

    @Column(name = "is_overdue", nullable = false)
    @Builder.Default
    private boolean isOverdue = false;

    @Column(name = "paid_at")
    private OffsetDateTime paidAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
