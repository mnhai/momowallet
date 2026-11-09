package com.wallet.modules.ekyc.dto;

import com.wallet.modules.ekyc.EkycStatus;

import java.time.OffsetDateTime;
import java.util.UUID;

public record EkycSessionResponse(
        UUID ekycId,
        UUID userId,
        EkycStatus status,
        OffsetDateTime createdAt
) {}
