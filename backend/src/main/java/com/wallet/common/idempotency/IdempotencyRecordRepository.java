package com.wallet.common.idempotency;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.OffsetDateTime;
import java.util.Optional;
import java.util.UUID;

public interface IdempotencyRecordRepository extends JpaRepository<IdempotencyRecord, Long> {

    @Query("SELECT r FROM IdempotencyRecord r WHERE r.idempotencyKey = :key AND (r.userId = :userId OR (:userId IS NULL AND r.userId IS NULL))")
    Optional<IdempotencyRecord> findByKeyAndUser(@Param("key") String key, @Param("userId") UUID userId);

    @Modifying
    @Query("DELETE FROM IdempotencyRecord r WHERE r.expiresAt < :now")
    int deleteExpiredRecords(@Param("now") OffsetDateTime now);
}

