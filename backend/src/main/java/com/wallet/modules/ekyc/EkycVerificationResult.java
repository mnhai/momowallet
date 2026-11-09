package com.wallet.modules.ekyc;

import java.time.LocalDate;

public record EkycVerificationResult(
        boolean valid,
        String idCardNumber,
        String fullName,
        LocalDate dateOfBirth,
        String gender,
        String address,
        double faceMatchScore,
        String errorCode,
        String errorMessage
) {}
