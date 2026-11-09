package com.wallet.modules.automation.reconciliation;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReconciliationRunResponse {
    private UUID id;
    private LocalDate runDate;
    private String status;
    private Integer totalAccountsChecked;
    private Long totalBalance;
    private Long totalHeldBalance;
    private Long deltaSum;
    private Integer issuesCount;
    private String errorMessage;
    private OffsetDateTime createdAt;
    private List<ReconciliationIssueResponse> issues;

    public static ReconciliationRunResponse from(ReconciliationRun run) {
        if (run == null) return null;
        List<ReconciliationIssueResponse> issueResponses = run.getIssues() != null
                ? run.getIssues().stream().map(ReconciliationIssueResponse::from).toList()
                : List.of();

        return ReconciliationRunResponse.builder()
                .id(run.getId())
                .runDate(run.getRunDate())
                .status(run.getStatus())
                .totalAccountsChecked(run.getTotalAccountsChecked())
                .totalBalance(run.getTotalBalance())
                .totalHeldBalance(run.getTotalHeldBalance())
                .deltaSum(run.getDeltaSum())
                .issuesCount(run.getIssuesCount())
                .errorMessage(run.getErrorMessage())
                .createdAt(run.getCreatedAt())
                .issues(issueResponses)
                .build();
    }
}
