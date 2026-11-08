package com.wallet.modules.auth;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

@Service
public class SessionManager {

    private final SessionRepository sessionRepository;
    private final UserDeviceRepository userDeviceRepository;
    private final long refreshTokenValiditySeconds;

    public SessionManager(SessionRepository sessionRepository,
                          UserDeviceRepository userDeviceRepository,
                          @Value("${app.jwt.refresh-token-expiration-seconds:2592000}") long refreshTokenValiditySeconds) {
        this.sessionRepository = sessionRepository;
        this.userDeviceRepository = userDeviceRepository;
        this.refreshTokenValiditySeconds = refreshTokenValiditySeconds;
    }

    public record TokenSession(Session session, String plainRefreshToken) {}

    @Transactional
    public TokenSession createSession(UUID userId, String deviceId, String ip, String userAgent) {
        UUID familyId = UUID.randomUUID();
        String plainRefreshToken = UUID.randomUUID().toString().replace("-", "") + UUID.randomUUID().toString().replace("-", "");
        String hash = OtpService.sha256(plainRefreshToken);

        Session session = Session.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .deviceId(deviceId != null ? deviceId : "unknown")
                .familyId(familyId)
                .refreshTokenHash(hash)
                .expiresAt(OffsetDateTime.now().plusSeconds(refreshTokenValiditySeconds))
                .ip(ip)
                .userAgent(userAgent)
                .build();

        sessionRepository.save(session);
        return new TokenSession(session, plainRefreshToken);
    }

    @Transactional(noRollbackFor = AppException.class)
    public TokenSession rotateSession(String plainRefreshToken, String ip, String userAgent) {
        String hash = OtpService.sha256(plainRefreshToken.trim());
        Session existingSession = sessionRepository.findByRefreshTokenHash(hash)
                .orElseThrow(() -> new AppException(ErrorCode.SESSION_EXPIRED, "Refresh token không hợp lệ hoặc đã hết hạn"));

        // Reuse detection check (BR-03 & Security Best Practice)
        if (existingSession.getRevokedAt() != null) {
            // Token đã bị thu hồi mà lại được sử dụng lại => Cảnh báo tấn công Token Reuse!
            List<Session> familySessions = sessionRepository.findAllByFamilyIdAndRevokedAtIsNull(existingSession.getFamilyId());
            for (Session s : familySessions) {
                s.setRevokedAt(OffsetDateTime.now());
                s.setRevokedReason("REUSE_DETECTED");
            }
            sessionRepository.saveAll(familySessions);
            throw new AppException(ErrorCode.SESSION_EXPIRED, "Phát hiện token bị tái sử dụng. Toàn bộ phiên liên quan đã bị thu hồi.");
        }

        if (OffsetDateTime.now().isAfter(existingSession.getExpiresAt())) {
            existingSession.setRevokedAt(OffsetDateTime.now());
            existingSession.setRevokedReason("EXPIRED");
            sessionRepository.save(existingSession);
            throw new AppException(ErrorCode.SESSION_EXPIRED, "Refresh token đã hết hạn");
        }

        // Revoke the old session
        existingSession.setRevokedAt(OffsetDateTime.now());
        existingSession.setRevokedReason("ROTATED");
        sessionRepository.save(existingSession);

        // Issue new token in same family
        String newPlainRefreshToken = UUID.randomUUID().toString().replace("-", "") + UUID.randomUUID().toString().replace("-", "");
        String newHash = OtpService.sha256(newPlainRefreshToken);

        Session newSession = Session.builder()
                .id(UUID.randomUUID())
                .userId(existingSession.getUserId())
                .deviceId(existingSession.getDeviceId())
                .familyId(existingSession.getFamilyId())
                .refreshTokenHash(newHash)
                .expiresAt(OffsetDateTime.now().plusSeconds(refreshTokenValiditySeconds))
                .ip(ip != null ? ip : existingSession.getIp())
                .userAgent(userAgent != null ? userAgent : existingSession.getUserAgent())
                .build();

        sessionRepository.save(newSession);
        return new TokenSession(newSession, newPlainRefreshToken);
    }

    @Transactional
    public void revokeSessionByToken(String plainRefreshToken, String reason) {
        String hash = OtpService.sha256(plainRefreshToken.trim());
        sessionRepository.findByRefreshTokenHash(hash).ifPresent(session -> {
            session.setRevokedAt(OffsetDateTime.now());
            session.setRevokedReason(reason != null ? reason : "LOGOUT");
            sessionRepository.save(session);

            // Xóa push token của thiết bị theo checklist #13
            userDeviceRepository.findByUserIdAndDeviceId(session.getUserId(), session.getDeviceId()).ifPresent(device -> {
                device.setPushToken(null);
                device.setRevokedAt(OffsetDateTime.now());
                userDeviceRepository.save(device);
            });
        });
    }

    @Transactional
    public void revokeAllUserSessions(UUID userId, String reason) {
        List<Session> sessions = sessionRepository.findAllByUserIdAndRevokedAtIsNull(userId);
        for (Session s : sessions) {
            s.setRevokedAt(OffsetDateTime.now());
            s.setRevokedReason(reason != null ? reason : "REVOKED_ALL");
        }
        sessionRepository.saveAll(sessions);
    }

    @Transactional
    public void revokeOtherUserSessions(UUID userId, String currentDeviceId, String reason) {
        List<Session> sessions = sessionRepository.findAllByUserIdAndDeviceIdNotAndRevokedAtIsNull(userId, currentDeviceId);
        for (Session s : sessions) {
            s.setRevokedAt(OffsetDateTime.now());
            s.setRevokedReason(reason != null ? reason : "REVOKED_OTHERS");
        }
        sessionRepository.saveAll(sessions);
    }
}
