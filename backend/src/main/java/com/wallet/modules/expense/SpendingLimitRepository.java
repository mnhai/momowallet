package com.wallet.modules.expense;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface SpendingLimitRepository extends JpaRepository<SpendingLimit, UUID> {

    List<SpendingLimit> findAllByUserIdOrderByCreatedAtDesc(UUID userId);

    List<SpendingLimit> findAllByUserIdAndStatusOrderByCreatedAtDesc(UUID userId, SpendingLimitStatus status);

    Optional<SpendingLimit> findByIdAndUserId(UUID id, UUID userId);

    @Query("SELECT sl FROM SpendingLimit sl WHERE sl.userId = :userId AND sl.status = :status AND sl.startDate <= :date AND sl.endDate >= :date")
    List<SpendingLimit> findActiveLimitsOnDate(@Param("userId") UUID userId,
                                              @Param("date") LocalDate date,
                                              @Param("status") SpendingLimitStatus status);

    @Query("SELECT sl FROM SpendingLimit sl WHERE sl.userId = :userId AND sl.status = 'ACTIVE' AND sl.periodType = :periodType AND sl.startDate = :startDate AND sl.endDate = :endDate")
    Optional<SpendingLimit> findActiveLimitForSamePeriod(@Param("userId") UUID userId,
                                                        @Param("periodType") LimitPeriodType periodType,
                                                        @Param("startDate") LocalDate startDate,
                                                        @Param("endDate") LocalDate endDate);
}
