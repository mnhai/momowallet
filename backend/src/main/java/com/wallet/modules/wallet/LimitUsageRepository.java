package com.wallet.modules.wallet;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface LimitUsageRepository extends JpaRepository<LimitUsage, LimitUsageId> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT l FROM LimitUsage l WHERE l.id = :id")
    Optional<LimitUsage> findByIdForUpdate(@Param("id") LimitUsageId id);
}
