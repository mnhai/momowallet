package com.wallet.modules.auth;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class StepUpService {

    public static final int AUTH_TOKEN_TTL_SECONDS = 120;
    private static final int CHALLENGE_TTL_MINUTES = 10;
    private static final int MAX_ATTEMPTS = 5;

    private final AuthChallengeRepository challengeRepository;
    private final OtpService otpService;
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public StepUpService(AuthChallengeRepository challengeRepository,
                         OtpService otpService,
                         UserRepository userRepository,
                         PasswordEncoder passwordEncoder) {
        this.challengeRepository = challengeRepository;
        this.otpService = otpService;
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional
    public AuthChallenge createChallenge(UUID userId,
                                         String subjectType,
                                         String subjectId,
                                         String purpose,
                                         String allowedMethods,
                                         String bindingHash,
                                         String destination) {
        if (bindingHash == null || bindingHash.isBlank()) {
            bindingHash = OtpService.sha256(subjectType + ":" + subjectId + ":" + purpose + ":" + UUID.randomUUID());
        }

        AuthChallenge challenge = AuthChallenge.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .subjectType(subjectType)
                .subjectId(subjectId)
                .purpose(purpose)
                .bindingHash(bindingHash)
                .allowedMethods(allowedMethods != null ? allowedMethods : "OTP")
                .status("CREATED")
                .attempts(0)
                .maxAttempts(MAX_ATTEMPTS)
                .expiresAt(OffsetDateTime.now().plusMinutes(CHALLENGE_TTL_MINUTES))
                .build();

        challenge = challengeRepository.save(challenge);

        if (challenge.getAllowedMethods().toUpperCase().contains("OTP") && destination != null) {
            otpService.sendOtp(challenge.getId(), destination, "SMS");
        }

        return challenge;
    }

    @Transactional(noRollbackFor = AppException.class)
    public String verifyChallenge(UUID challengeId, String method, String code, String bindingHash) {
        AuthChallenge challenge = challengeRepository.findById(challengeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy phiên xác thực bảo mật"));

        if ("LOCKED".equalsIgnoreCase(challenge.getStatus())) {
            throw new AppException(ErrorCode.CHALLENGE_LOCKED, "Phiên xác thực đã bị khóa do nhập sai quá nhiều lần");
        }

        if ("VERIFIED".equalsIgnoreCase(challenge.getStatus()) || "CONSUMED".equalsIgnoreCase(challenge.getStatus())) {
            throw new AppException(ErrorCode.AUTH_TOKEN_USED, "Phiên xác thực đã hoàn tất");
        }

        if (OffsetDateTime.now().isAfter(challenge.getExpiresAt())) {
            challenge.setStatus("EXPIRED");
            challengeRepository.save(challenge);
            throw new AppException(ErrorCode.OTP_EXPIRED, "Phiên xác thực đã hết hạn");
        }

        if (bindingHash != null && !bindingHash.isBlank() && !challenge.getBindingHash().equalsIgnoreCase(bindingHash)) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Ràng buộc bảo mật không khớp");
        }

        if (challenge.getAttempts() >= challenge.getMaxAttempts()) {
            challenge.setStatus("LOCKED");
            challengeRepository.save(challenge);
            throw new AppException(ErrorCode.CHALLENGE_LOCKED, "Đã vượt quá số lần thử cho phép");
        }

        boolean verified = false;
        String m = method != null ? method.toUpperCase() : "OTP";

        if ("OTP".equals(m)) {
            verified = otpService.verifyOtp(challengeId, code);
        } else if ("PIN".equals(m)) {
            if (challenge.getUserId() == null) {
                throw new AppException(ErrorCode.AUTH_METHOD_UNAVAILABLE, "Không thể xác thực PIN cho yêu cầu này");
            }
            User user = userRepository.findById(challenge.getUserId())
                    .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND));
            if (user.getPinHash() == null) {
                throw new AppException(ErrorCode.AUTH_METHOD_UNAVAILABLE, "Người dùng chưa cài đặt mã PIN");
            }
            verified = passwordEncoder.matches(code, user.getPinHash());
        } else if ("PASSWORD".equals(m)) {
            if (challenge.getUserId() == null) {
                throw new AppException(ErrorCode.AUTH_METHOD_UNAVAILABLE, "Không thể xác thực mật khẩu cho yêu cầu này");
            }
            User user = userRepository.findById(challenge.getUserId())
                    .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND));
            verified = passwordEncoder.matches(code, user.getPasswordHash());
        } else {
            throw new AppException(ErrorCode.AUTH_METHOD_UNAVAILABLE, "Phương thức xác thực không hỗ trợ: " + method);
        }

        if (!verified) {
            challenge.setAttempts(challenge.getAttempts() + 1);
            if (challenge.getAttempts() >= challenge.getMaxAttempts()) {
                challenge.setStatus("LOCKED");
                challengeRepository.save(challenge);
                throw new AppException(ErrorCode.CHALLENGE_LOCKED, "Đã vượt quá 5 lần thử, phiên xác thực bị khóa");
            }
            challengeRepository.save(challenge);
            if ("PIN".equals(m)) {
                throw new AppException(ErrorCode.PIN_INVALID, "Mã PIN không chính xác");
            }
            throw new AppException(ErrorCode.OTP_INVALID, "Mã OTP không chính xác");
        }

        // Issued single-use authToken
        String plainAuthToken = UUID.randomUUID().toString().replace("-", "") + UUID.randomUUID().toString().replace("-", "");
        String tokenHash = OtpService.sha256(plainAuthToken);

        challenge.setStatus("VERIFIED");
        challenge.setVerifiedMethod(m);
        challenge.setVerifiedAt(OffsetDateTime.now());
        challenge.setAuthTokenHash(tokenHash);
        challenge.setAuthTokenExpiresAt(OffsetDateTime.now().plusSeconds(AUTH_TOKEN_TTL_SECONDS));

        challengeRepository.save(challenge);
        return plainAuthToken;
    }

    @Transactional
    public AuthChallenge consumeAuthToken(String plainAuthToken, String expectedPurpose, String expectedSubjectId, String expectedBindingHash) {
        if (plainAuthToken == null || plainAuthToken.isBlank()) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Thiếu mã xác thực bảo mật X-Auth-Token");
        }

        String hash = OtpService.sha256(plainAuthToken.trim());
        AuthChallenge challenge = challengeRepository.findByAuthTokenHash(hash)
                .orElseThrow(() -> new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Mã xác thực bảo mật không hợp lệ"));

        if ("CONSUMED".equalsIgnoreCase(challenge.getStatus())) {
            throw new AppException(ErrorCode.AUTH_TOKEN_USED, "Mã xác thực bảo mật đã được sử dụng");
        }

        if (!"VERIFIED".equalsIgnoreCase(challenge.getStatus())) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Mã xác thực bảo mật chưa được chứng thực hợp lệ");
        }

        if (challenge.getAuthTokenExpiresAt() == null || OffsetDateTime.now().isAfter(challenge.getAuthTokenExpiresAt())) {
            challenge.setStatus("EXPIRED");
            challengeRepository.save(challenge);
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Mã xác thực bảo mật đã hết hạn");
        }

        if (expectedPurpose != null && !challenge.getPurpose().equalsIgnoreCase(expectedPurpose)) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Mục đích xác thực không khớp");
        }

        if (expectedSubjectId != null && !challenge.getSubjectId().equalsIgnoreCase(expectedSubjectId)) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Đối tượng xác thực không khớp");
        }

        if (expectedBindingHash != null && !challenge.getBindingHash().equalsIgnoreCase(expectedBindingHash)) {
            throw new AppException(ErrorCode.AUTH_TOKEN_INVALID, "Ràng buộc bảo mật của token không khớp");
        }

        challenge.setStatus("CONSUMED");
        return challengeRepository.save(challenge);
    }
}
