package com.wallet.modules.bank.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UnlinkCheckResponse {
    private boolean canUnlink;
    private String reason;
}
