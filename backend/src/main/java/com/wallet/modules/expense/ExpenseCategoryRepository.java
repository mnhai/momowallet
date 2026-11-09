package com.wallet.modules.expense;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface ExpenseCategoryRepository extends JpaRepository<ExpenseCategory, UUID> {
    List<ExpenseCategory> findAllByIsActiveTrueOrderBySortOrderAsc();
    Optional<ExpenseCategory> findByCode(String code);
    Optional<ExpenseCategory> findByIdAndIsActiveTrue(UUID id);
}
