package com.wallet.modules.expense;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface SpendingLimitAlertRepository extends JpaRepository<SpendingLimitAlert, UUID> {
    Optional<SpendingLimitAlert> findByLimitIdAndThreshold(UUID limitId, Integer threshold);
    List<SpendingLimitAlert> findAllByLimitIdOrderByThresholdAsc(UUID limitId);
    List<SpendingLimitAlert> findAllByLimitIdIn(Collection<UUID> limitIds);
    void deleteAllByLimitId(UUID limitId);
}
