package com.wallet.modules.transaction.dto;

import com.wallet.modules.wallet.TransactionStatus;
import com.wallet.modules.wallet.TransactionType;
import lombok.Builder;

import java.time.OffsetDateTime;
import java.util.UUID;

@Builder
public record TransactionResponse(
        UUID id,
        String code,
        TransactionType type,
        TransactionStatus status,
        Long amount,
        Long fee,
        Long totalAmount,
        OffsetDateTime createdAt,
        OffsetDateTime completedAt,
        String failureReason,
        String note,
        CounterpartyInfo counterpartyInfo,
        com.wallet.modules.expense.dto.ExpenseCategoryResponse category,
        String direction,
        Long signedAmount
) {}
