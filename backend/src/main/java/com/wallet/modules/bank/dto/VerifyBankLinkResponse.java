package com.wallet.modules.bank.dto;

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
public class VerifyBankLinkResponse {
    private UUID verificationId;
    private UUID challengeId;
    private String accountHolderNameMasked;
    private String accountNumberMasked;
    private OffsetDateTime expiresAt;
}
