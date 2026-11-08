package com.wallet.modules.auth;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.dto.ChallengeRequest;
import com.wallet.modules.auth.dto.ChallengeResponse;
import com.wallet.modules.auth.dto.VerifyChallengeRequest;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/auth/challenges")
public class ChallengeController {

    private final StepUpService stepUpService;
    private final AuthChallengeRepository challengeRepository;
    private final OtpService otpService;
    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRequestRepository;

    public ChallengeController(StepUpService stepUpService,
                               AuthChallengeRepository challengeRepository,
                               OtpService otpService,
                               UserRepository userRepository,
                               RegistrationRequestRepository registrationRequestRepository) {
        this.stepUpService = stepUpService;
        this.challengeRepository = challengeRepository;
        this.otpService = otpService;
        this.userRepository = userRepository;
        this.registrationRequestRepository = registrationRequestRepository;
    }

    private UUID getOptionalCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.getPrincipal() instanceof UUID userId) {
            return userId;
        }
        return null;
    }

    @PostMapping
    public ResponseEntity<ApiResponse<ChallengeResponse>> createChallenge(@Valid @RequestBody ChallengeRequest request) {
        UUID userId = request.getUserId() != null ? request.getUserId() : getOptionalCurrentUserId();

        String destination = null;
        if (userId != null) {
            destination = userRepository.findById(userId).map(User::getPhone).orElse(null);
        } else if ("REGISTRATION".equalsIgnoreCase(request.getSubjectType())) {
            try {
                UUID regId = UUID.fromString(request.getSubjectId());
                destination = registrationRequestRepository.findById(regId).map(RegistrationRequest::getPhone).orElse(null);
            } catch (Exception ignored) {}
        }

        AuthChallenge challenge = stepUpService.createChallenge(
                userId,
                request.getSubjectType(),
                request.getSubjectId(),
                request.getPurpose(),
                request.getAllowedMethods() != null ? request.getAllowedMethods() : "OTP",
                request.getBindingHash(),
                destination
        );

        ChallengeResponse response = ChallengeResponse.builder()
                .challengeId(challenge.getId())
                .status(challenge.getStatus())
                .allowedMethods(challenge.getAllowedMethods())
                .destinationMasked(destination != null ? OtpService.maskDestination(destination) : null)
                .remainingAttempts(challenge.getMaxAttempts())
                .build();

        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/verify")
    public ResponseEntity<ApiResponse<ChallengeResponse>> verifyChallenge(
            @PathVariable("id") UUID challengeId,
            @Valid @RequestBody VerifyChallengeRequest request) {
        String authToken = stepUpService.verifyChallenge(
                challengeId,
                request.getMethod(),
                request.getCode(),
                request.getBindingHash()
        );

        AuthChallenge challenge = challengeRepository.findById(challengeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND));

        ChallengeResponse response = ChallengeResponse.builder()
                .challengeId(challenge.getId())
                .status(challenge.getStatus())
                .allowedMethods(challenge.getAllowedMethods())
                .authToken(authToken)
                .authTokenExpiresIn((long) StepUpService.AUTH_TOKEN_TTL_SECONDS)
                .remainingAttempts(challenge.getMaxAttempts() - challenge.getAttempts())
                .build();

        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/otp/resend")
    public ResponseEntity<ApiResponse<Void>> resendOtp(@PathVariable("id") UUID challengeId) {
        AuthChallenge challenge = challengeRepository.findById(challengeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy challenge"));

        String destination = null;
        if (challenge.getUserId() != null) {
            destination = userRepository.findById(challenge.getUserId()).map(User::getPhone).orElse(null);
        } else if ("REGISTRATION".equalsIgnoreCase(challenge.getSubjectType())) {
            try {
                UUID regId = UUID.fromString(challenge.getSubjectId());
                destination = registrationRequestRepository.findById(regId).map(RegistrationRequest::getPhone).orElse(null);
            } catch (Exception ignored) {}
        }

        if (destination == null) {
            destination = "0900000000";
        }

        otpService.sendOtp(challenge.getId(), destination, "SMS");
        return ResponseEntity.ok(ApiResponse.ok(null));
    }
}
