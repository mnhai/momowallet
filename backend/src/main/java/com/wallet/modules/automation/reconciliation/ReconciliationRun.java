package com.wallet.modules.automation.reconciliation;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "reconciliation_runs", indexes = {
        @Index(name = "idx_reconciliation_runs_date", columnList = "run_date DESC")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ReconciliationRun {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "run_date", nullable = false)
    private LocalDate runDate;

    @Column(nullable = false, length = 32)
    private String status; // SUCCESS, DISCREPANCY, FAILED

    @Column(name = "total_accounts_checked", nullable = false)
    @Builder.Default
    private Integer totalAccountsChecked = 0;

    @Column(name = "total_balance", nullable = false)
    @Builder.Default
    private Long totalBalance = 0L;

    @Column(name = "total_held_balance", nullable = false)
    @Builder.Default
    private Long totalHeldBalance = 0L;

    @Column(name = "delta_sum", nullable = false)
    @Builder.Default
    private Long deltaSum = 0L;

    @Column(name = "issues_count", nullable = false)
    @Builder.Default
    private Integer issuesCount = 0;

    @Column(name = "error_message", columnDefinition = "TEXT")
    private String errorMessage;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @OneToMany(mappedBy = "run", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    @Builder.Default
    private List<ReconciliationIssue> issues = new ArrayList<>();
}
