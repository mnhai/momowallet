package com.wallet.modules.bank.dto;

import com.wallet.modules.bank.Bank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BankResponse {
    private UUID id;
    private String code;
    private String name;
    private String logoUrl;
    private Boolean isSupported;
    private Integer sortOrder;

    public static BankResponse fromEntity(Bank bank) {
        if (bank == null) return null;
        return BankResponse.builder()
                .id(bank.getId())
                .code(bank.getCode())
                .name(bank.getName())
                .logoUrl(bank.getLogoUrl())
                .isSupported(bank.getIsSupported())
                .sortOrder(bank.getSortOrder())
                .build();
    }
}
