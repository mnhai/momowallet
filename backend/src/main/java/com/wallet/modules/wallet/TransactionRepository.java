package com.wallet.modules.wallet;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface TransactionRepository extends JpaRepository<Transaction, UUID> {

    Optional<Transaction> findByCode(String code);

    Optional<Transaction> findByIdempotencyKey(String idempotencyKey);

    long countByBankLinkIdAndStatus(UUID bankLinkId, TransactionStatus status);

    Page<Transaction> findByInitiatorUserIdOrCounterpartyUserIdOrderByCreatedAtDesc(UUID initiatorUserId, UUID counterpartyUserId, Pageable pageable);
}
