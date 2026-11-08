package com.wallet.modules.user;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.user.dto.SetPinRequest;
import com.wallet.modules.user.dto.UpdateProfileRequest;
import com.wallet.modules.user.dto.UpdateSettingsRequest;
import com.wallet.modules.user.dto.UserResponse;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/me")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<UserResponse>> getProfile() {
        UUID userId = getCurrentUserId();
        UserResponse response = userService.getProfile(userId);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PatchMapping
    public ResponseEntity<ApiResponse<UserResponse>> updateProfile(@Valid @RequestBody UpdateProfileRequest request) {
        UUID userId = getCurrentUserId();
        UserResponse response = userService.updateProfile(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PutMapping("/security/pin")
    public ResponseEntity<ApiResponse<Void>> setPin(@Valid @RequestBody SetPinRequest request) {
        UUID userId = getCurrentUserId();
        userService.setPin(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @PutMapping("/settings")
    public ResponseEntity<ApiResponse<UserResponse>> updateSettings(@RequestBody UpdateSettingsRequest request) {
        UUID userId = getCurrentUserId();
        UserResponse response = userService.updateSettings(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
