package com.wallet.modules.transaction.dto;

import lombok.Builder;
import java.util.UUID;

@Builder
public record RecipientLookupResponse(
        UUID recipientId,
        String fullName,
        String phoneMasked
) {}
