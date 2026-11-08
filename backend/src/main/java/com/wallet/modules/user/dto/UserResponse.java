package com.wallet.modules.user.dto;

import com.wallet.modules.user.User;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.OffsetDateTime;
import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UserResponse {
    private UUID id;
    private String phone;
    private String email;
    private String fullName;
    private String status;
    private String ekycStatus;
    private boolean hasPin;
    private boolean biometricLoginEnabled;
    private boolean pushEnabled;
    private OffsetDateTime createdAt;

    public static UserResponse fromUser(User user) {
        return UserResponse.builder()
                .id(user.getId())
                .phone(user.getPhone())
                .email(user.getEmail())
                .fullName(user.getFullName())
                .status(user.getStatus())
                .ekycStatus(user.getEkycStatus())
                .hasPin(user.getPinHash() != null && !user.getPinHash().isBlank())
                .biometricLoginEnabled(user.isBiometricLoginEnabled())
                .pushEnabled(user.isPushEnabled())
                .createdAt(user.getCreatedAt())
                .build();
    }
}
