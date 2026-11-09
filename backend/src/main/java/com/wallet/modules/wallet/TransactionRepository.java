package com.wallet.modules.wallet;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface TransactionRepository extends JpaRepository<Transaction, UUID>, org.springframework.data.jpa.repository.JpaSpecificationExecutor<Transaction> {

    Optional<Transaction> findByCode(String code);

    Optional<Transaction> findByIdempotencyKey(String idempotencyKey);

    long countByBankLinkIdAndStatus(UUID bankLinkId, TransactionStatus status);

    Page<Transaction> findByInitiatorUserIdOrCounterpartyUserIdOrderByCreatedAtDesc(UUID initiatorUserId, UUID counterpartyUserId, Pageable pageable);

    java.util.List<Transaction> findByStatus(TransactionStatus status);

    @org.springframework.data.jpa.repository.Query("SELECT t FROM Transaction t WHERE (t.initiatorUserId = :userId OR t.counterpartyUserId = :userId) " +
           "AND t.status = :status AND t.createdAt >= :fromUtc AND t.createdAt < :toUtc ORDER BY t.createdAt ASC")
    java.util.List<Transaction> findUserTransactionsInPeriod(
            @org.springframework.data.repository.query.Param("userId") UUID userId,
            @org.springframework.data.repository.query.Param("status") TransactionStatus status,
            @org.springframework.data.repository.query.Param("fromUtc") java.time.OffsetDateTime fromUtc,
            @org.springframework.data.repository.query.Param("toUtc") java.time.OffsetDateTime toUtc);
}
