package com.wallet.modules.bank;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface BankLinkRepository extends JpaRepository<BankLink, UUID> {

    List<BankLink> findByUserIdAndStatus(UUID userId, BankLinkStatus status);

    Optional<BankLink> findByIdAndUserId(UUID id, UUID userId);

    boolean existsByUserIdAndBankIdAndAccountNumberHashAndStatusIn(
            UUID userId, UUID bankId, String accountNumberHash, Collection<BankLinkStatus> statuses);

    long countByUserIdAndBankIdAndAccountNumberHashAndStatusIn(
            UUID userId, UUID bankId, String accountNumberHash, Collection<BankLinkStatus> statuses);
}
