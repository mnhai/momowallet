package com.wallet.modules.auth;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.OffsetDateTime;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface RegistrationRequestRepository extends JpaRepository<RegistrationRequest, UUID> {
    Optional<RegistrationRequest> findByPhoneAndStatus(String phone, String status);
    Optional<RegistrationRequest> findByChallengeId(UUID challengeId);
    boolean existsByPhoneAndStatusAndExpiresAtAfter(String phone, String status, OffsetDateTime expiresAt);
}
