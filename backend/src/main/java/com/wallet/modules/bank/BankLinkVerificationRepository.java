package com.wallet.modules.bank;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface BankLinkVerificationRepository extends JpaRepository<BankLinkVerification, UUID> {

    Optional<BankLinkVerification> findByIdAndUserIdAndStatus(UUID id, UUID userId, VerificationStatus status);
}
