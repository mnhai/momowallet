package com.wallet.modules.bnpl;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface PaymentServiceRepository extends JpaRepository<PaymentService, UUID> {

    List<PaymentService> findByIsActiveTrueAndBnplSupportedTrue();

    Optional<PaymentService> findByCode(String code);
}
