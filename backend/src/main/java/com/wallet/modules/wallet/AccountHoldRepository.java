package com.wallet.modules.wallet;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface AccountHoldRepository extends JpaRepository<AccountHold, Long> {

    Optional<AccountHold> findByTransactionId(UUID transactionId);

    Optional<AccountHold> findByTransactionIdAndStatus(UUID transactionId, HoldStatus status);

    List<AccountHold> findByAccountIdAndStatus(UUID accountId, HoldStatus status);
}
