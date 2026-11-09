package com.wallet.modules.bnpl;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface BnplRepaymentAllocationRepository extends JpaRepository<BnplRepaymentAllocation, UUID> {

    List<BnplRepaymentAllocation> findByRepaymentIdOrderByOrderNoAsc(UUID repaymentId);
}
