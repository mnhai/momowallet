package com.wallet.modules.savings;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface TailocInterestDailyRepository extends JpaRepository<TailocInterestDaily, Long> {
    Optional<TailocInterestDaily> findByTailocAccountIdAndAccrualDate(UUID tailocAccountId, LocalDate accrualDate);

    List<TailocInterestDaily> findAllByTailocAccountIdOrderByAccrualDateDesc(UUID tailocAccountId);

    List<TailocInterestDaily> findAllByTailocAccountIdAndStatus(UUID tailocAccountId, InterestStatus status);

    @Query("SELECT COALESCE(SUM(t.interest), 0) FROM TailocInterestDaily t WHERE t.tailocAccountId = :accountId AND t.status = :status")
    BigDecimal sumInterestByAccountIdAndStatus(@Param("accountId") UUID accountId, @Param("status") InterestStatus status);

    @Query("SELECT t FROM TailocInterestDaily t WHERE t.tailocAccountId = :accountId AND t.status = 'ACCRUED' AND t.accrualDate >= :startDate AND t.accrualDate <= :endDate")
    List<TailocInterestDaily> findAccruedByAccountIdAndDateRange(
            @Param("accountId") UUID accountId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate);
}
