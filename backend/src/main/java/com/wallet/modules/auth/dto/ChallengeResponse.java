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
public class ChallengeResponse {
    private UUID challengeId;
    private String status;
    private String allowedMethods;
    private String destinationMasked;
    private String authToken;
    private Long authTokenExpiresIn;
    private int remainingAttempts;
}
