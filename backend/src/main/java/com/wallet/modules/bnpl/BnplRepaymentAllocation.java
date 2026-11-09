package com.wallet.modules.bnpl;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "bnpl_repayment_allocations")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class BnplRepaymentAllocation {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "repayment_id", nullable = false)
    private UUID repaymentId;

    @Column(name = "debt_id", nullable = false)
    private UUID debtId;

    @Column(name = "order_no", nullable = false)
    @Builder.Default
    private Integer orderNo = 1;

    @Column(name = "principal_paid", nullable = false)
    @Builder.Default
    private Long principalPaid = 0L;

    @Column(name = "fee_paid", nullable = false)
    @Builder.Default
    private Long feePaid = 0L;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;
}
