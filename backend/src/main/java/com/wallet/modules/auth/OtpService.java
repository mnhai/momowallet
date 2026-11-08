package com.wallet.modules.auth;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.OffsetDateTime;
import java.util.HexFormat;
import java.util.UUID;

@Service
public class OtpService {

    private static final Logger log = LoggerFactory.getLogger(OtpService.class);
    private static final int OTP_EXPIRY_MINUTES = 5;
    private static final int RESEND_COOLDOWN_SECONDS = 60;
    private static final SecureRandom RANDOM = new SecureRandom();
    private static volatile String lastGeneratedOtp;

    public static String getLastGeneratedOtp() {
        return lastGeneratedOtp;
    }

    private final OtpCodeRepository otpCodeRepository;

    public OtpService(OtpCodeRepository otpCodeRepository) {
        this.otpCodeRepository = otpCodeRepository;
    }

    @Transactional
    public OtpCode sendOtp(UUID challengeId, String destination, String channel) {
        var existingOtp = otpCodeRepository.findFirstByChallengeIdOrderByCreatedAtDesc(challengeId);
        int resendCount = 0;
        if (existingOtp.isPresent()) {
            OtpCode prev = existingOtp.get();
            if (prev.getSentAt().plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(OffsetDateTime.now())) {
                throw new AppException(ErrorCode.OTP_RESEND_TOO_SOON, "Vui lòng đợi 60 giây trước khi yêu cầu mã OTP mới");
            }
            resendCount = prev.getResendCount() + 1;
        }

        String plainCode = String.format("%06d", RANDOM.nextInt(1_000_000));
        lastGeneratedOtp = plainCode;
        log.info(">>> GENERATED OTP for challenge {}: {} (destination: {}) <<<", challengeId, plainCode, destination);

        String hashed = sha256(plainCode);
        String maskedDestination = maskDestination(destination);

        OtpCode otpCode = OtpCode.builder()
                .challengeId(challengeId)
                .channel(channel != null ? channel : "SMS")
                .destinationMasked(maskedDestination)
                .codeHash(hashed)
                .expiresAt(OffsetDateTime.now().plusMinutes(OTP_EXPIRY_MINUTES))
                .attempts(0)
                .status("SENT")
                .sentAt(OffsetDateTime.now())
                .resendCount(resendCount)
                .build();

        return otpCodeRepository.save(otpCode);
    }

    @Transactional
    public boolean verifyOtp(UUID challengeId, String code) {
        OtpCode otpCode = otpCodeRepository.findFirstByChallengeIdOrderByCreatedAtDesc(challengeId)
                .orElseThrow(() -> new AppException(ErrorCode.OTP_INVALID, "Mã OTP không hợp lệ hoặc chưa được gửi"));

        if (!"SENT".equals(otpCode.getStatus())) {
            throw new AppException(ErrorCode.OTP_INVALID, "Mã OTP đã được xử lý hoặc không hợp lệ");
        }

        if (OffsetDateTime.now().isAfter(otpCode.getExpiresAt())) {
            otpCode.setStatus("EXPIRED");
            otpCodeRepository.save(otpCode);
            throw new AppException(ErrorCode.OTP_EXPIRED, "Mã OTP đã hết hạn, vui lòng yêu cầu mã mới");
        }

        otpCode.setAttempts(otpCode.getAttempts() + 1);

        String incomingHash = sha256(code.trim());
        if (!otpCode.getCodeHash().equalsIgnoreCase(incomingHash)) {
            otpCodeRepository.save(otpCode);
            return false;
        }

        otpCode.setStatus("VERIFIED");
        otpCodeRepository.save(otpCode);
        return true;
    }

    public static String sha256(String input) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] encodedhash = digest.digest(input.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(encodedhash);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 algorithm not available", e);
        }
    }

    public static String maskDestination(String destination) {
        if (destination == null || destination.length() < 4) {
            return "****";
        }
        int len = destination.length();
        int visiblePrefix = Math.min(3, len / 3);
        int visibleSuffix = Math.min(3, len / 3);
        String prefix = destination.substring(0, visiblePrefix);
        String suffix = destination.substring(len - visibleSuffix);
        String stars = "*".repeat(Math.max(4, len - visiblePrefix - visibleSuffix));
        return prefix + stars + suffix;
    }
}
