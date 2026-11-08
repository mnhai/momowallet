package com.wallet.modules.bank.dto;

import com.wallet.modules.bank.Bank;
import com.wallet.modules.bank.BankLink;
import com.wallet.modules.bank.BankLinkStatus;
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
public class BankLinkResponse {
    private UUID id;
    private UUID bankId;
    private String bankCode;
    private String bankName;
    private String logoUrl;
    private String accountNumberMasked;
    private String accountHolderName;
    private BankLinkStatus status;
    private OffsetDateTime linkedAt;

    public static BankLinkResponse fromEntity(BankLink link, Bank bank) {
        if (link == null) return null;
        Bank effectiveBank = bank != null ? bank : link.getBank();
        return BankLinkResponse.builder()
                .id(link.getId())
                .bankId(link.getBankId())
                .bankCode(effectiveBank != null ? effectiveBank.getCode() : null)
                .bankName(effectiveBank != null ? effectiveBank.getName() : null)
                .logoUrl(effectiveBank != null ? effectiveBank.getLogoUrl() : null)
                .accountNumberMasked(link.getAccountNumberMasked())
                .accountHolderName(link.getAccountHolderName())
                .status(link.getStatus())
                .linkedAt(link.getLinkedAt())
                .build();
    }
}
