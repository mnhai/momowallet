package com.wallet.modules.automation.reconciliation;

import com.wallet.modules.wallet.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.*;

@Service
public class LedgerReconciliationService {

    private static final Logger log = LoggerFactory.getLogger(LedgerReconciliationService.class);

    private final AccountRepository accountRepository;
    private final LedgerEntryRepository ledgerEntryRepository;
    private final TransactionRepository transactionRepository;
    private final ReconciliationRunRepository runRepository;
    private final ReconciliationIssueRepository issueRepository;

    public LedgerReconciliationService(AccountRepository accountRepository,
                                       LedgerEntryRepository ledgerEntryRepository,
                                       TransactionRepository transactionRepository,
                                       ReconciliationRunRepository runRepository,
                                       ReconciliationIssueRepository issueRepository) {
        this.accountRepository = accountRepository;
        this.ledgerEntryRepository = ledgerEntryRepository;
        this.transactionRepository = transactionRepository;
        this.runRepository = runRepository;
        this.issueRepository = issueRepository;
    }

    @Scheduled(cron = "0 0 1 * * *") // Daily at 01:00 AM
    public void scheduledNightlyReconciliation() {
        log.info("Starting scheduled nightly ledger zero-sum reconciliation...");
        runReconciliation(LocalDate.now());
    }

    @Transactional
    public ReconciliationRunResponse runReconciliation(LocalDate runDate) {
        if (runDate == null) {
            runDate = LocalDate.now();
        }

        log.info("Executing ledger reconciliation for runDate: {}", runDate);

        List<Account> accounts = accountRepository.findAll();
        List<Object[]> accountDeltas = ledgerEntryRepository.sumDeltaGroupedByAccountId();
        Map<UUID, Long> accountDeltaMap = new HashMap<>();
        for (Object[] row : accountDeltas) {
            UUID accId = (UUID) row[0];
            Long deltaSum = row[1] != null ? ((Number) row[1]).longValue() : 0L;
            accountDeltaMap.put(accId, deltaSum);
        }

        List<ReconciliationIssue> issues = new ArrayList<>();
        long totalBalance = 0L;
        long totalHeldBalance = 0L;

        // 1. Check each account balance against its sum(delta) and allowNegative constraints
        for (Account account : accounts) {
            long currentBalance = account.getBalance() != null ? account.getBalance() : 0L;
            long heldBalance = account.getHeldBalance() != null ? account.getHeldBalance() : 0L;
            long expectedDelta = accountDeltaMap.getOrDefault(account.getId(), 0L);

            totalBalance += currentBalance;
            totalHeldBalance += heldBalance;

            // Check balance mismatch
            if (currentBalance != expectedDelta) {
                issues.add(ReconciliationIssue.builder()
                        .accountId(account.getId())
                        .issueType("BALANCE_MISMATCH")
                        .expectedValue(expectedDelta)
                        .actualValue(currentBalance)
                        .details(String.format("Account %s balance (%d) != ledger delta sum (%d)",
                                account.getId(), currentBalance, expectedDelta))
                        .build());
            }

            // Check non-negative balance constraint
            if (!account.isAllowNegative()) {
                if (currentBalance < 0 || heldBalance < 0 || heldBalance > currentBalance) {
                    issues.add(ReconciliationIssue.builder()
                            .accountId(account.getId())
                            .issueType("NEGATIVE_BALANCE")
                            .expectedValue(0L)
                            .actualValue(currentBalance)
                            .details(String.format("Account %s violates non-negative rule: balance=%d, heldBalance=%d",
                                    account.getId(), currentBalance, heldBalance))
                            .build());
                }
            }
        }

        // 2. Check each SUCCESS transaction: double-entry sum(delta) == 0
        List<Transaction> successTxns = transactionRepository.findByStatus(TransactionStatus.SUCCESS);
        List<Object[]> txnDeltas = ledgerEntryRepository.sumDeltaGroupedByTransactionId();
        Map<UUID, Long> txnDeltaMap = new HashMap<>();
        for (Object[] row : txnDeltas) {
            UUID txnId = (UUID) row[0];
            Long deltaSum = row[1] != null ? ((Number) row[1]).longValue() : 0L;
            txnDeltaMap.put(txnId, deltaSum);
        }

        for (Transaction txn : successTxns) {
            long deltaSum = txnDeltaMap.getOrDefault(txn.getId(), 0L);
            if (deltaSum != 0L) {
                issues.add(ReconciliationIssue.builder()
                        .accountId(null)
                        .issueType("LEDGER_IMBALANCE")
                        .expectedValue(0L)
                        .actualValue(deltaSum)
                        .details(String.format("Transaction %s (%s) ledger entries sum to %d != 0",
                                txn.getId(), txn.getCode(), deltaSum))
                        .build());
            }
        }

        Long deltaSumTotal = ledgerEntryRepository.sumAllDelta();
        if (deltaSumTotal == null) {
            deltaSumTotal = 0L;
        }

        String runStatus = issues.isEmpty() ? "SUCCESS" : "DISCREPANCY";

        ReconciliationRun run = ReconciliationRun.builder()
                .runDate(runDate)
                .status(runStatus)
                .totalAccountsChecked(accounts.size())
                .totalBalance(totalBalance)
                .totalHeldBalance(totalHeldBalance)
                .deltaSum(deltaSumTotal)
                .issuesCount(issues.size())
                .build();

        ReconciliationRun savedRun = runRepository.save(run);

        for (ReconciliationIssue issue : issues) {
            issue.setRun(savedRun);
            issueRepository.save(issue);
        }
        savedRun.setIssues(issues);

        log.info("Ledger reconciliation completed: runId={}, status={}, issues={}",
                savedRun.getId(), runStatus, issues.size());

        return ReconciliationRunResponse.from(savedRun);
    }

    @Transactional(readOnly = true)
    public ReconciliationRunResponse getLatestRun() {
        return runRepository.findTopByOrderByCreatedAtDesc()
                .map(run -> {
                    List<ReconciliationIssue> issues = issueRepository.findByRunId(run.getId());
                    run.setIssues(issues);
                    return ReconciliationRunResponse.from(run);
                })
                .orElse(null);
    }
}
