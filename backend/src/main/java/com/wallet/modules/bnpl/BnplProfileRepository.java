package com.wallet.modules.bnpl;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface BnplProfileRepository extends JpaRepository<BnplProfile, UUID> {

    Optional<BnplProfile> findByUserId(UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT p FROM BnplProfile p WHERE p.userId = :userId")
    Optional<BnplProfile> findByUserIdForUpdate(@Param("userId") UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT p FROM BnplProfile p WHERE p.id = :id")
    Optional<BnplProfile> findByIdForUpdate(@Param("id") UUID id);

    boolean existsByUserId(UUID userId);
}
