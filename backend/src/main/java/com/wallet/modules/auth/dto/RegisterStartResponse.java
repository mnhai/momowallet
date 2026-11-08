package com.wallet.modules.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RegisterStartResponse {
    private UUID registrationId;
    private UUID challengeId;
    private String destinationMasked;
    private long expiresInSeconds;
}
