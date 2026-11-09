package com.wallet.modules.expense.dto;

import lombok.Builder;

import java.util.UUID;

@Builder
public record CategoryExpenseStat(
        UUID categoryId,
        String code,
        String nameVi,
        String nameEn,
        String icon,
        Long amount,
        Double percentage,
        Long transactionCount
) {}
