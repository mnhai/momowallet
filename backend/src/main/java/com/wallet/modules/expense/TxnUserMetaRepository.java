package com.wallet.modules.expense;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface TxnUserMetaRepository extends JpaRepository<TxnUserMeta, UUID> {
    Optional<TxnUserMeta> findByUserIdAndTransactionId(UUID userId, UUID transactionId);
    List<TxnUserMeta> findAllByUserIdAndTransactionIdIn(UUID userId, Collection<UUID> transactionIds);
}
