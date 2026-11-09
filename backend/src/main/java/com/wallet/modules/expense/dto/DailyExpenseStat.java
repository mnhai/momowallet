package com.wallet.modules.expense.dto;

import lombok.Builder;

import java.time.LocalDate;

@Builder
public record DailyExpenseStat(
        LocalDate date,
        Long expense,
        Long income
) {}
