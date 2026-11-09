package com.wallet.modules.automation.reconciliation;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.OffsetDateTime;
import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReconciliationIssueResponse {
    private Long id;
    private UUID accountId;
    private String issueType;
    private Long expectedValue;
    private Long actualValue;
    private String details;
    private OffsetDateTime createdAt;

    public static ReconciliationIssueResponse from(ReconciliationIssue issue) {
        if (issue == null) return null;
        return ReconciliationIssueResponse.builder()
                .id(issue.getId())
                .accountId(issue.getAccountId())
                .issueType(issue.getIssueType())
                .expectedValue(issue.getExpectedValue())
                .actualValue(issue.getActualValue())
                .details(issue.getDetails())
                .createdAt(issue.getCreatedAt())
                .build();
    }
}
