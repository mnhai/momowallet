package com.wallet.modules.automation.reconciliation;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "reconciliation_issues", indexes = {
        @Index(name = "idx_reconciliation_issues_run", columnList = "run_id")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ReconciliationIssue {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "run_id", nullable = false)
    @JsonIgnore
    private ReconciliationRun run;

    @Column(name = "account_id")
    private UUID accountId;

    @Column(name = "issue_type", nullable = false, length = 64)
    private String issueType; // LEDGER_IMBALANCE, BALANCE_MISMATCH, NEGATIVE_BALANCE, TRANSACTION_NON_ZERO

    @Column(name = "expected_value")
    private Long expectedValue;

    @Column(name = "actual_value")
    private Long actualValue;

    @Column(columnDefinition = "TEXT")
    private String details;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;
}
