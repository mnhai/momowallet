package com.wallet.modules.auth.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ChallengeRequest {
    private UUID userId;

    @NotBlank(message = "subjectType không được để trống")
    private String subjectType;

    @NotBlank(message = "subjectId không được để trống")
    private String subjectId;

    @NotBlank(message = "purpose không được để trống")
    private String purpose;

    private String bindingHash;

    private String allowedMethods;
}
