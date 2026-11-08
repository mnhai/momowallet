package com.wallet.modules.auth;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.user.dto.UserResponse;
import com.wallet.modules.wallet.WalletService;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.Map;
import java.util.UUID;

@Service
public class AuthService {

    private static final String DUMMY_BCRYPT_HASH = "$2a$10$wT8K5q7K6B8tW6I8bL1j0uW1eL7eL6j0uW1eL7eL6j0uW1eL7eL6j";

    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRequestRepository;
    private final UserDeviceRepository userDeviceRepository;
    private final SessionManager sessionManager;
    private final StepUpService stepUpService;
    private final JwtTokenProvider jwtTokenProvider;
    private final PasswordEncoder passwordEncoder;
    private final OutboxPublisher outboxPublisher;
    private final WalletService walletService;

    public AuthService(UserRepository userRepository,
                       RegistrationRequestRepository registrationRequestRepository,
                       UserDeviceRepository userDeviceRepository,
                       SessionManager sessionManager,
                       StepUpService stepUpService,
                       JwtTokenProvider jwtTokenProvider,
                       PasswordEncoder passwordEncoder,
                       OutboxPublisher outboxPublisher,
                       WalletService walletService) {
        this.userRepository = userRepository;
        this.registrationRequestRepository = registrationRequestRepository;
        this.userDeviceRepository = userDeviceRepository;
        this.sessionManager = sessionManager;
        this.stepUpService = stepUpService;
        this.jwtTokenProvider = jwtTokenProvider;
        this.passwordEncoder = passwordEncoder;
        this.outboxPublisher = outboxPublisher;
        this.walletService = walletService;
    }

    @Transactional
    public RegisterStartResponse registerStart(RegisterStartRequest request) {
        if (userRepository.existsByPhone(request.getPhone())) {
            throw new AppException(ErrorCode.PHONE_ALREADY_EXISTS, "Số điện thoại này đã được đăng ký tài khoản");
        }

        if (registrationRequestRepository.existsByPhoneAndStatusAndExpiresAtAfter(
                request.getPhone(), "PENDING_OTP", OffsetDateTime.now())) {
            throw new AppException(ErrorCode.PHONE_ALREADY_EXISTS, "Số điện thoại đang có yêu cầu đăng ký chờ xác thực");
        }

        String normalizedEmail = (request.getEmail() != null && !request.getEmail().isBlank())
                ? request.getEmail().trim().toLowerCase()
                : null;

        if (normalizedEmail != null && userRepository.existsByEmail(normalizedEmail)) {
            throw new AppException(ErrorCode.EMAIL_ALREADY_EXISTS, "Email này đã được sử dụng");
        }

        UUID requestId = UUID.randomUUID();
        String hashedPassword = passwordEncoder.encode(request.getPassword());

        RegistrationRequest regRequest = RegistrationRequest.builder()
                .requestId(requestId)
                .phone(request.getPhone())
                .email(normalizedEmail)
                .fullName(request.getFullName().trim())
                .passwordHash(hashedPassword)
                .status("PENDING_OTP")
                .expiresAt(OffsetDateTime.now().plusMinutes(15))
                .build();

        regRequest = registrationRequestRepository.save(regRequest);

        AuthChallenge challenge = stepUpService.createChallenge(
                null,
                "REGISTRATION",
                requestId.toString(),
                "REGISTER",
                "OTP",
                null,
                request.getPhone()
        );

        regRequest.setChallengeId(challenge.getId());
        registrationRequestRepository.save(regRequest);

        return RegisterStartResponse.builder()
                .registrationId(requestId)
                .challengeId(challenge.getId())
                .destinationMasked(OtpService.maskDestination(request.getPhone()))
                .expiresInSeconds(900)
                .build();
    }

    @Transactional
    public AuthResponse registerComplete(RegisterCompleteRequest request, String authToken, String ip, String userAgent) {
        RegistrationRequest regRequest = registrationRequestRepository.findById(request.getRegistrationId())
                .orElseThrow(() -> new AppException(ErrorCode.REGISTRATION_NOT_FOUND, "Không tìm thấy yêu cầu đăng ký"));

        if (!"PENDING_OTP".equals(regRequest.getStatus()) || OffsetDateTime.now().isAfter(regRequest.getExpiresAt())) {
            throw new AppException(ErrorCode.REGISTRATION_EXPIRED, "Yêu cầu đăng ký đã hết hạn hoặc đã hoàn thành");
        }

        stepUpService.consumeAuthToken(authToken, "REGISTER", regRequest.getRequestId().toString(), null);

        if (userRepository.existsByPhone(regRequest.getPhone())) {
            throw new AppException(ErrorCode.PHONE_ALREADY_EXISTS, "Số điện thoại này đã được đăng ký tài khoản");
        }

        String normalizedEmail = (regRequest.getEmail() != null && !regRequest.getEmail().isBlank())
                ? regRequest.getEmail().trim().toLowerCase()
                : null;

        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(regRequest.getPhone())
                .email(normalizedEmail)
                .fullName(regRequest.getFullName())
                .passwordHash(regRequest.getPasswordHash())
                .status("ACTIVE")
                .phoneVerifiedAt(OffsetDateTime.now())
                .build();

        user = userRepository.save(user);

        // Module 4: Tự động khởi tạo ví chính (MAIN_WALLET) cho người dùng mới
        walletService.createMainWallet(user.getId());

        regRequest.setStatus("COMPLETED");
        registrationRequestRepository.save(regRequest);

        upsertDevice(user.getId(), request.getDeviceId(), request.getPlatform(), request.getModel());

        SessionManager.TokenSession tokenSession = sessionManager.createSession(
                user.getId(),
                request.getDeviceId(),
                ip,
                userAgent
        );

        outboxPublisher.publish(
                "USER_REGISTERED",
                "USER",
                user.getId().toString(),
                Map.of(
                        "userId", user.getId().toString(),
                        "phone", user.getPhone(),
                        "fullName", user.getFullName(),
                        "status", user.getStatus()
                )
        );

        String accessToken = jwtTokenProvider.generateToken(user.getId(), user.getPhone());

        return AuthResponse.builder()
                .accessToken(accessToken)
                .refreshToken(tokenSession.plainRefreshToken())
                .tokenType("Bearer")
                .expiresIn(jwtTokenProvider.getAccessTokenValiditySeconds())
                .user(UserResponse.fromUser(user))
                .build();
    }

    @Transactional(noRollbackFor = AppException.class)
    public AuthResponse login(LoginRequest request, String ip, String userAgent) {
        User user = userRepository.findByPhone(request.getPhone()).orElse(null);
        if (user == null) {
            passwordEncoder.matches(request.getPassword(), DUMMY_BCRYPT_HASH);
            throw new AppException(ErrorCode.INVALID_CREDENTIALS, "Số điện thoại hoặc mật khẩu không chính xác");
        }

        if (user.getLockedUntil() != null) {
            if (OffsetDateTime.now().isBefore(user.getLockedUntil())) {
                throw new AppException(ErrorCode.LOGIN_TEMP_LOCKED, "Tài khoản bị tạm khóa do nhập sai nhiều lần. Vui lòng thử lại sau.");
            } else {
                user.setLockedUntil(null);
                user.setFailedLoginCount(0);
                user.setStatus("ACTIVE");
            }
        }

        if (!passwordEncoder.matches(request.getPassword(), user.getPasswordHash())) {
            int newFailedCount = user.getFailedLoginCount() + 1;
            user.setFailedLoginCount(newFailedCount);
            if (newFailedCount >= 5) {
                user.setStatus("LOCKED");
                user.setLockedUntil(OffsetDateTime.now().plusMinutes(15));
                userRepository.save(user);
                throw new AppException(ErrorCode.LOGIN_TEMP_LOCKED, "Tài khoản bị tạm khóa 15 phút do nhập sai mật khẩu 5 lần liên tiếp");
            }
            userRepository.save(user);
            throw new AppException(ErrorCode.INVALID_CREDENTIALS, "Số điện thoại hoặc mật khẩu không chính xác");
        }

        user.setFailedLoginCount(0);
        user.setLockedUntil(null);
        userRepository.save(user);

        if (request.getDeviceId() != null && !request.getDeviceId().isBlank()) {
            upsertDevice(user.getId(), request.getDeviceId(), request.getPlatform(), request.getModel());
        }

        SessionManager.TokenSession tokenSession = sessionManager.createSession(
                user.getId(),
                request.getDeviceId(),
                ip,
                userAgent
        );

        String accessToken = jwtTokenProvider.generateToken(user.getId(), user.getPhone());

        return AuthResponse.builder()
                .accessToken(accessToken)
                .refreshToken(tokenSession.plainRefreshToken())
                .tokenType("Bearer")
                .expiresIn(jwtTokenProvider.getAccessTokenValiditySeconds())
                .user(UserResponse.fromUser(user))
                .build();
    }

    @Transactional(noRollbackFor = AppException.class)
    public AuthResponse refreshToken(RefreshTokenRequest request, String ip, String userAgent) {
        SessionManager.TokenSession tokenSession = sessionManager.rotateSession(request.getRefreshToken(), ip, userAgent);
        User user = userRepository.findById(tokenSession.session().getUserId())
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng"));

        String accessToken = jwtTokenProvider.generateToken(user.getId(), user.getPhone());

        return AuthResponse.builder()
                .accessToken(accessToken)
                .refreshToken(tokenSession.plainRefreshToken())
                .tokenType("Bearer")
                .expiresIn(jwtTokenProvider.getAccessTokenValiditySeconds())
                .user(UserResponse.fromUser(user))
                .build();
    }

    @Transactional
    public void logout(String plainRefreshToken) {
        if (plainRefreshToken != null && !plainRefreshToken.isBlank()) {
            sessionManager.revokeSessionByToken(plainRefreshToken, "LOGOUT");
        }
    }

    @Transactional
    public ChallengeResponse forgotPassword(ForgotPasswordRequest request) {
        User user = userRepository.findByPhone(request.getPhone())
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Số điện thoại chưa được đăng ký tài khoản"));

        AuthChallenge challenge = stepUpService.createChallenge(
                user.getId(),
                "RESET_PASSWORD",
                user.getId().toString(),
                "RESET_PASSWORD",
                "OTP",
                null,
                user.getPhone()
        );

        return ChallengeResponse.builder()
                .challengeId(challenge.getId())
                .status(challenge.getStatus())
                .allowedMethods(challenge.getAllowedMethods())
                .destinationMasked(OtpService.maskDestination(user.getPhone()))
                .remainingAttempts(challenge.getMaxAttempts())
                .build();
    }

    @Transactional
    public void resetPassword(ResetPasswordRequest request, String authToken) {
        User user = userRepository.findByPhone(request.getPhone())
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Số điện thoại chưa được đăng ký"));

        stepUpService.consumeAuthToken(authToken, "RESET_PASSWORD", user.getId().toString(), null);

        user.setPasswordHash(passwordEncoder.encode(request.getNewPassword()));
        user.setFailedLoginCount(0);
        user.setLockedUntil(null);
        user.setStatus("ACTIVE");
        userRepository.save(user);

        // Hủy toàn bộ sessions cũ theo BR-03 và checklist #15
        sessionManager.revokeAllUserSessions(user.getId(), "PASSWORD_RESET");
    }

    @Transactional
    public void changePassword(UUID userId, ChangePasswordRequest request, String currentDeviceId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng"));

        if (!passwordEncoder.matches(request.getCurrentPassword(), user.getPasswordHash())) {
            throw new AppException(ErrorCode.INVALID_CURRENT_PASSWORD, "Mật khẩu hiện tại không chính xác");
        }

        if (passwordEncoder.matches(request.getNewPassword(), user.getPasswordHash())) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Mật khẩu mới không được trùng với mật khẩu cũ");
        }

        user.setPasswordHash(passwordEncoder.encode(request.getNewPassword()));
        userRepository.save(user);

        // Giữ lại phiên hiện tại trong khi hủy các phiên khác theo checklist #16
        sessionManager.revokeOtherUserSessions(userId, currentDeviceId != null ? currentDeviceId : "current", "PASSWORD_CHANGED");
    }

    private void upsertDevice(UUID userId, String deviceId, String platform, String model) {
        if (deviceId == null || deviceId.isBlank()) {
            return;
        }
        var existing = userDeviceRepository.findByUserIdAndDeviceId(userId, deviceId);
        if (existing.isPresent()) {
            UserDevice device = existing.get();
            device.setLastSeenAt(OffsetDateTime.now());
            device.setRevokedAt(null);
            if (model != null) device.setModel(model);
            userDeviceRepository.save(device);
        } else {
            UserDevice device = UserDevice.builder()
                    .userId(userId)
                    .deviceId(deviceId)
                    .platform(platform != null ? platform : "UNKNOWN")
                    .model(model)
                    .lastSeenAt(OffsetDateTime.now())
                    .build();
            userDeviceRepository.save(device);
        }
    }
}
