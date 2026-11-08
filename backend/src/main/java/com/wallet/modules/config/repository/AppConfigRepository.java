package com.wallet.modules.config.repository;

import com.wallet.modules.config.entity.AppConfig;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;

public interface AppConfigRepository extends JpaRepository<AppConfig, String> {

    @Query("SELECT c FROM AppConfig c WHERE c.key = :key AND " +
           "(c.effectiveFrom IS NULL OR c.effectiveFrom <= :now) AND " +
           "(c.effectiveTo IS NULL OR c.effectiveTo >= :now)")
    Optional<AppConfig> findActiveByKey(@Param("key") String key, @Param("now") OffsetDateTime now);

    @Query("SELECT c FROM AppConfig c WHERE " +
           "(c.effectiveFrom IS NULL OR c.effectiveFrom <= :now) AND " +
           "(c.effectiveTo IS NULL OR c.effectiveTo >= :now)")
    List<AppConfig> findAllActive(@Param("now") OffsetDateTime now);
}

