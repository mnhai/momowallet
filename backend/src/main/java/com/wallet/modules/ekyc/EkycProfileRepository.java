package com.wallet.modules.ekyc;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface EkycProfileRepository extends JpaRepository<EkycProfile, UUID> {

    Optional<EkycProfile> findByIdAndUserId(UUID id, UUID userId);

    Optional<EkycProfile> findTopByUserIdOrderByCreatedAtDesc(UUID userId);

    boolean existsByIdCardNumberHashAndStatus(String idCardNumberHash, EkycStatus status);

    boolean existsByIdCardNumberHashAndStatusAndUserIdNot(String idCardNumberHash, EkycStatus status, UUID userId);
}
