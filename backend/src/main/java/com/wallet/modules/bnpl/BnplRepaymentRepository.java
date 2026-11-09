package com.wallet.modules.bnpl;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface BnplRepaymentRepository extends JpaRepository<BnplRepayment, UUID> {

    List<BnplRepayment> findByUserIdOrderByCreatedAtDesc(UUID userId);

    List<BnplRepayment> findByProfileIdOrderByCreatedAtDesc(UUID profileId);
}
