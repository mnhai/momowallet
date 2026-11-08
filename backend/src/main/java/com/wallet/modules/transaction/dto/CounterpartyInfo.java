package com.wallet.modules.transaction.dto;

import lombok.Builder;

@Builder
public record CounterpartyInfo(
        String name,
        String phoneMasked,
        String bankName,
        String accountNumberMasked
) {}
