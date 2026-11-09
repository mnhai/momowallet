package com.wallet.modules.expense.dto;

import lombok.Builder;

import java.time.LocalDate;
import java.util.List;

@Builder
public record ExpenseStatsResponse(
        LocalDate startDate,
        LocalDate endDate,
        Long totalExpense,
        Long totalIncome,
        Long netCashflow,
        List<CategoryExpenseStat> byCategory,
        List<DailyExpenseStat> dailyStats
) {}
