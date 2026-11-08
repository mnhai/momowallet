package com.wallet.modules.wallet;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class WalletResponse {
    private UUID id;
    private Long balance;
    private Long heldBalance;
    private Long availableBalance;
    private String currency;
    private String status;

    public static WalletResponse fromAccount(Account account) {
        return WalletResponse.builder()
                .id(account.getId())
                .balance(account.getBalance())
                .heldBalance(account.getHeldBalance())
                .availableBalance(account.getAvailableBalance())
                .currency(account.getCurrency())
                .status(account.getStatus().name())
                .build();
    }
}
