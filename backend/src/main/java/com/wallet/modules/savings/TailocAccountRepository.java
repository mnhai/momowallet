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
public interface TailocAccountRepository extends JpaRepository<TailocAccount, UUID> {
    Optional<TailocAccount> findByUserId(UUID userId);
    List<TailocAccount> findAllByStatusNot(TailocStatus status);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT ta FROM TailocAccount ta WHERE ta.userId = :userId")
    Optional<TailocAccount> findByUserIdForUpdate(@Param("userId") UUID userId);
}
