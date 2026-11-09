package com.wallet.modules.ekyc.dto;

import com.wallet.modules.ekyc.EkycStatus;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.UUID;

public record EkycProfileResponse(
        UUID id,
        UUID userId,
        String idCardNumber,
        String fullName,
        LocalDate dateOfBirth,
        String gender,
        String address,
        String frontImageUrl,
        String backImageUrl,
        String selfieImageUrl,
        EkycStatus status,
        String rejectionReason,
        OffsetDateTime verifiedAt
) {}
