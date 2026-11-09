package com.wallet.modules.automation.reconciliation;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface ReconciliationIssueRepository extends JpaRepository<ReconciliationIssue, Long> {
    List<ReconciliationIssue> findByRunId(UUID runId);
}
