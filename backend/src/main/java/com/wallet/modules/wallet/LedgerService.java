package com.wallet.modules.wallet;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;

@Service
public class LedgerService {

    private final AccountRepository accountRepository;
    private final LedgerEntryRepository ledgerEntryRepository;

    public LedgerService(AccountRepository accountRepository,
                         LedgerEntryRepository ledgerEntryRepository) {
        this.accountRepository = accountRepository;
        this.ledgerEntryRepository = ledgerEntryRepository;
    }

    /**
     * Executes double-entry posting with pessimistic locking ordered by accountId to prevent deadlocks.
     * Invariants enforced:
     * 1. sum(delta) == 0
     * 2. Non-negative account balance must not drop below 0 or below held_balance
     */
    @Transactional
    public List<LedgerEntry> executePosting(Transaction transaction, List<PostEntry> entries) {
        if (entries == null || entries.isEmpty()) {
            throw new AppException(ErrorCode.INTERNAL_SERVER_ERROR, "Ledger imbalance: sum of delta must be zero");
        }

        // 1. Double-entry invariant check: sum(delta) == 0
        long sumDelta = entries.stream().mapToLong(PostEntry::delta).sum();
        if (sumDelta != 0L) {
            throw new AppException(ErrorCode.INTERNAL_SERVER_ERROR, "Ledger imbalance: sum of delta must be zero");
        }

        // 2. Deadlock prevention: extract unique account IDs and sort ascending
        List<UUID> sortedAccountIds = entries.stream()
                .map(PostEntry::accountId)
                .distinct()
                .sorted()
                .toList();

        // 3. Acquire pessimistic write lock in ascending order
        Map<UUID, Account> accountMap = new HashMap<>();
        for (UUID accId : sortedAccountIds) {
            Account account = accountRepository.findByIdForUpdate(accId)
                    .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản: " + accId));
            accountMap.put(accId, account);
        }

        // 4. Validate balances and record ledger entries
        List<LedgerEntry> savedEntries = new ArrayList<>();
        for (PostEntry entry : entries) {
            Account account = accountMap.get(entry.accountId());
            long newBalance = account.getBalance() + entry.delta();

            if (!account.isAllowNegative() && (newBalance < 0 || newBalance < account.getHeldBalance())) {
                throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
            }

            account.setBalance(newBalance);
            accountRepository.save(account);

            LedgerEntry ledgerEntry = LedgerEntry.builder()
                    .transactionId(transaction.getId())
                    .accountId(account.getId())
                    .direction(entry.direction())
                    .amount(entry.amount())
                    .delta(entry.delta())
                    .postBalance(newBalance)
                    .build();

            savedEntries.add(ledgerEntryRepository.save(ledgerEntry));
        }

        return savedEntries;
    }
}
