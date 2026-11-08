package com.wallet.modules.auth;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface SessionRepository extends JpaRepository<Session, UUID> {
    Optional<Session> findByRefreshTokenHash(String refreshTokenHash);
    List<Session> findByFamilyId(UUID familyId);
    List<Session> findAllByUserIdAndRevokedAtIsNull(UUID userId);
    List<Session> findAllByFamilyIdAndRevokedAtIsNull(UUID familyId);
    List<Session> findAllByUserIdAndDeviceIdNotAndRevokedAtIsNull(UUID userId, String deviceId);
}
