package com.wallet.modules.savings;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface TermProductRepository extends JpaRepository<TermProduct, UUID> {
    List<TermProduct> findAllByIsActiveTrueOrderBySortOrderAsc();
    Optional<TermProduct> findByCode(String code);
    Optional<TermProduct> findByCodeAndIsActiveTrue(String code);
}
