package com.wallet.modules.expense;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;

@Entity
@Table(name = "txn_type_config")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TxnTypeConfig {

    @Id
    @Column(nullable = false, length = 50)
    private String type;

    @Column(name = "counts_as_expense_for_initiator", nullable = false)
    @Builder.Default
    private Boolean countsAsExpenseForInitiator = false;

    @Column(name = "counts_as_income_for_counterparty", nullable = false)
    @Builder.Default
    private Boolean countsAsIncomeForCounterparty = false;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;
}
