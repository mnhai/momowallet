package com.wallet.modules.user;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.user.dto.SetPinRequest;
import com.wallet.modules.user.dto.UpdateProfileRequest;
import com.wallet.modules.user.dto.UpdateSettingsRequest;
import com.wallet.modules.user.dto.UserResponse;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class UserService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public UserService(UserRepository userRepository, PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional(readOnly = true)
    public User getUserById(UUID id) {
        return userRepository.findById(id)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng"));
    }

    @Transactional(readOnly = true)
    public UserResponse getProfile(UUID id) {
        User user = getUserById(id);
        return UserResponse.fromUser(user);
    }

    @Transactional
    public UserResponse updateProfile(UUID id, UpdateProfileRequest request) {
        User user = getUserById(id);

        if (request.getPhone() != null && !request.getPhone().isBlank() && !request.getPhone().equals(user.getPhone())) {
            if (userRepository.existsByPhone(request.getPhone())) {
                throw new AppException(ErrorCode.PHONE_ALREADY_EXISTS, "Số điện thoại này đã được sử dụng");
            }
            user.setPhone(request.getPhone());
        }

        if (request.getEmail() != null && !request.getEmail().isBlank()) {
            String normalizedEmail = request.getEmail().trim().toLowerCase();
            if (!normalizedEmail.equalsIgnoreCase(user.getEmail())) {
                if (userRepository.existsByEmail(normalizedEmail)) {
                    throw new AppException(ErrorCode.EMAIL_ALREADY_EXISTS, "Email này đã được sử dụng");
                }
                user.setEmail(normalizedEmail);
            }
        }

        if (request.getFullName() != null && !request.getFullName().isBlank()) {
            user.setFullName(request.getFullName().trim());
        }

        User updated = userRepository.save(user);
        return UserResponse.fromUser(updated);
    }

    @Transactional
    public void setPin(UUID id, SetPinRequest request) {
        User user = getUserById(id);
        user.setPinHash(passwordEncoder.encode(request.getPin()));
        userRepository.save(user);
    }

    @Transactional
    public UserResponse updateSettings(UUID id, UpdateSettingsRequest request) {
        User user = getUserById(id);
        if (request.getBiometricLoginEnabled() != null) {
            user.setBiometricLoginEnabled(request.getBiometricLoginEnabled());
        }
        if (request.getPushEnabled() != null) {
            user.setPushEnabled(request.getPushEnabled());
        }
        User updated = userRepository.save(user);
        return UserResponse.fromUser(updated);
    }

    @Transactional
    public void lockUser(UUID id, int minutes) {
        User user = getUserById(id);
        user.setStatus("LOCKED");
        user.setLockedUntil(OffsetDateTime.now().plusMinutes(minutes));
        userRepository.save(user);
    }

    @Transactional
    public void unlockUser(UUID id) {
        User user = getUserById(id);
        user.setStatus("ACTIVE");
        user.setLockedUntil(null);
        user.setFailedLoginCount(0);
        userRepository.save(user);
    }
}
