package com.wallet.modules.wallet;

import java.util.UUID;

public record PostEntry(
        UUID accountId,
        LedgerDirection direction,
        Long amount,
        Long delta
) {
}
