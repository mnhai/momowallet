package com.wallet.modules.auth;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.dto.*;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    private String getClientIp(HttpServletRequest request) {
        String xf = request.getHeader("X-Forwarded-For");
        if (xf != null && !xf.isBlank()) {
            return xf.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Chưa xác thực danh tính");
        }
        return userId;
    }

    @PostMapping("/register/start")
    public ResponseEntity<ApiResponse<RegisterStartResponse>> registerStart(
            @Valid @RequestBody RegisterStartRequest request) {
        RegisterStartResponse response = authService.registerStart(request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/register/complete")
    public ResponseEntity<ApiResponse<AuthResponse>> registerComplete(
            @Valid @RequestBody RegisterCompleteRequest request,
            @RequestHeader(value = "X-Auth-Token", required = false) String authTokenHeader,
            @RequestParam(value = "authToken", required = false) String authTokenParam,
            HttpServletRequest httpRequest) {
        String authToken = authTokenHeader != null ? authTokenHeader : authTokenParam;
        String ip = getClientIp(httpRequest);
        String userAgent = httpRequest.getHeader("User-Agent");
        AuthResponse response = authService.registerComplete(request, authToken, ip, userAgent);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<AuthResponse>> login(
            @Valid @RequestBody LoginRequest request,
            HttpServletRequest httpRequest) {
        String ip = getClientIp(httpRequest);
        String userAgent = httpRequest.getHeader("User-Agent");
        AuthResponse response = authService.login(request, ip, userAgent);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/token/refresh")
    public ResponseEntity<ApiResponse<AuthResponse>> refreshToken(
            @Valid @RequestBody RefreshTokenRequest request,
            HttpServletRequest httpRequest) {
        String ip = getClientIp(httpRequest);
        String userAgent = httpRequest.getHeader("User-Agent");
        AuthResponse response = authService.refreshToken(request, ip, userAgent);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(
            @RequestBody(required = false) RefreshTokenRequest request) {
        if (request != null && request.getRefreshToken() != null) {
            authService.logout(request.getRefreshToken());
        }
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @PostMapping("/password/forgot")
    public ResponseEntity<ApiResponse<ChallengeResponse>> forgotPassword(
            @Valid @RequestBody ForgotPasswordRequest request) {
        ChallengeResponse response = authService.forgotPassword(request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/password/reset")
    public ResponseEntity<ApiResponse<Void>> resetPassword(
            @Valid @RequestBody ResetPasswordRequest request,
            @RequestHeader(value = "X-Auth-Token", required = false) String authTokenHeader,
            @RequestParam(value = "authToken", required = false) String authTokenParam) {
        String authToken = authTokenHeader != null ? authTokenHeader : authTokenParam;
        authService.resetPassword(request, authToken);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @PostMapping("/password/change")
    public ResponseEntity<ApiResponse<Void>> changePassword(
            @Valid @RequestBody ChangePasswordRequest request,
            @RequestHeader(value = "X-Device-Id", required = false) String deviceId) {
        UUID userId = getCurrentUserId();
        authService.changePassword(userId, request, deviceId);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }
}
