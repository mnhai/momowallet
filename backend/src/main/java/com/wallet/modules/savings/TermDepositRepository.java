package com.wallet.modules.savings;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface TermDepositRepository extends JpaRepository<TermDeposit, UUID> {
    List<TermDeposit> findAllByUserIdOrderByCreatedAtDesc(UUID userId);
    List<TermDeposit> findAllByUserIdAndStatusOrderByCreatedAtDesc(UUID userId, DepositStatus status);
    Optional<TermDeposit> findByIdAndUserId(UUID id, UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT td FROM TermDeposit td WHERE td.id = :id AND td.userId = :userId")
    Optional<TermDeposit> findByIdAndUserIdForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);
}
