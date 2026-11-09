package com.wallet.modules.bnpl;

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
public interface BnplDebtRepository extends JpaRepository<BnplDebt, UUID> {

    List<BnplDebt> findByUserIdOrderByDueDateAsc(UUID userId);

    List<BnplDebt> findByProfileIdAndStatusInOrderByDueDateAsc(UUID profileId, List<BnplDebtStatus> statuses);

    List<BnplDebt> findByUserIdAndStatusInOrderByDueDateAsc(UUID userId, List<BnplDebtStatus> statuses);

    long countByProfileIdAndStatus(UUID profileId, BnplDebtStatus status);

    List<BnplDebt> findByDueDateAndStatus(java.time.LocalDate dueDate, BnplDebtStatus status);

    List<BnplDebt> findByDueDateBeforeAndStatusNot(java.time.LocalDate dueDate, BnplDebtStatus status);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT d FROM BnplDebt d WHERE d.id = :id")
    Optional<BnplDebt> findByIdForUpdate(@Param("id") UUID id);
}
