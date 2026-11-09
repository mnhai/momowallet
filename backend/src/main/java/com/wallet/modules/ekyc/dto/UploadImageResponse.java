package com.wallet.modules.ekyc.dto;

import com.wallet.modules.ekyc.ImageSlot;

import java.util.List;
import java.util.UUID;

public record UploadImageResponse(
        UUID ekycId,
        ImageSlot slot,
        String imageUrl,
        List<ImageSlot> missingSlots,
        boolean readyToSubmit
) {}
