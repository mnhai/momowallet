package com.wallet.modules.wallet;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface LedgerEntryRepository extends JpaRepository<LedgerEntry, Long> {

    List<LedgerEntry> findByTransactionId(UUID transactionId);

    List<LedgerEntry> findByAccountIdOrderByCreatedAtDesc(UUID accountId);

    @org.springframework.data.jpa.repository.Query("SELECT l.accountId, COALESCE(SUM(l.delta), 0) FROM LedgerEntry l GROUP BY l.accountId")
    List<Object[]> sumDeltaGroupedByAccountId();

    @org.springframework.data.jpa.repository.Query("SELECT l.transactionId, COALESCE(SUM(l.delta), 0) FROM LedgerEntry l GROUP BY l.transactionId")
    List<Object[]> sumDeltaGroupedByTransactionId();

    @org.springframework.data.jpa.repository.Query("SELECT COALESCE(SUM(l.delta), 0) FROM LedgerEntry l")
    Long sumAllDelta();
}
