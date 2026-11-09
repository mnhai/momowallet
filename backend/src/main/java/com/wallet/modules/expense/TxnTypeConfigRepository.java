package com.wallet.modules.expense;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface TxnTypeConfigRepository extends JpaRepository<TxnTypeConfig, String> {
    Optional<TxnTypeConfig> findByType(String type);
}
