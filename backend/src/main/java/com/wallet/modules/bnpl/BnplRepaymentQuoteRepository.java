package com.wallet.modules.bnpl;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface BnplRepaymentQuoteRepository extends JpaRepository<BnplRepaymentQuote, UUID> {

    Optional<BnplRepaymentQuote> findByIdAndUserId(UUID id, UUID userId);
}
