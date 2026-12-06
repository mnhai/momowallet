package com.wallet.modules.expense;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.CategoryExpenseStat;
import com.wallet.modules.expense.dto.DailyExpenseStat;
import com.wallet.modules.expense.dto.ExpenseStatsResponse;
import com.wallet.modules.wallet.Transaction;
import com.wallet.modules.wallet.TransactionRepository;
import com.wallet.modules.wallet.TransactionStatus;
import com.wallet.modules.wallet.TransactionType;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
@Transactional(readOnly = true)
public class ExpenseStatsService {

    public static final ZoneId VN_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");
    private static final long MAX_QUERY_DAYS = 366;

    private final TransactionRepository transactionRepository;
    private final TxnTypeConfigRepository txnTypeConfigRepository;
    private final TxnUserMetaRepository txnUserMetaRepository;
    private final ExpenseCategoryRepository expenseCategoryRepository;

    public ExpenseStatsService(TransactionRepository transactionRepository,
                               TxnTypeConfigRepository txnTypeConfigRepository,
                               TxnUserMetaRepository txnUserMetaRepository,
                               ExpenseCategoryRepository expenseCategoryRepository) {
        this.transactionRepository = transactionRepository;
        this.txnTypeConfigRepository = txnTypeConfigRepository;
        this.txnUserMetaRepository = txnUserMetaRepository;
        this.expenseCategoryRepository = expenseCategoryRepository;
    }

    public ExpenseStatsResponse getStats(UUID userId, LocalDate fromDate, LocalDate toDate) {
        LocalDate today = LocalDate.now(VN_ZONE);
        LocalDate from = fromDate != null ? fromDate : today.withDayOfMonth(1);
        LocalDate to = toDate != null ? toDate : today;

        validateDateRange(from, to);

        OffsetDateTime fromUtc = from.atStartOfDay(VN_ZONE).toOffsetDateTime();
        OffsetDateTime toUtc = to.plusDays(1).atStartOfDay(VN_ZONE).toOffsetDateTime();

        List<Transaction> transactions = transactionRepository.findUserTransactionsInPeriod(
                userId, TransactionStatus.SUCCESS, fromUtc, toUtc);

        Map<String, TxnTypeConfig> typeConfigMap = txnTypeConfigRepository.findAll().stream()
                .collect(Collectors.toMap(TxnTypeConfig::getType, Function.identity(), (a, b) -> a));

        List<UUID> txnIds = transactions.stream().map(Transaction::getId).toList();
        Map<UUID, UUID> txnCategoryMap = txnUserMetaRepository.findAllByUserIdAndTransactionIdIn(userId, txnIds).stream()
                .filter(m -> m.getCategoryId() != null)
                .collect(Collectors.toMap(TxnUserMeta::getTransactionId, TxnUserMeta::getCategoryId, (a, b) -> a));

        Map<UUID, ExpenseCategory> categoryMap = expenseCategoryRepository.findAll().stream()
                .collect(Collectors.toMap(ExpenseCategory::getId, Function.identity(), (a, b) -> a));

        long totalExpense = 0L;
        long totalIncome = 0L;

        // Grouping by category code for expense
        Map<String, CategoryAccumulator> categoryMapAccumulator = new LinkedHashMap<>();
        // Grouping by date
        Map<LocalDate, DailyAccumulator> dailyMap = new TreeMap<>();

        // Initialize daily map for all dates in range
        LocalDate curr = from;
        while (!curr.isAfter(to)) {
            dailyMap.put(curr, new DailyAccumulator());
            curr = curr.plusDays(1);
        }

        for (Transaction txn : transactions) {
            TransactionType type = txn.getType();
            String typeStr = type.name();
            TxnTypeConfig cfg = typeConfigMap.get(typeStr);
            long amount = txn.getAmount() != null ? txn.getAmount() : 0L;
            LocalDate txnDate = txn.getCreatedAt().atZoneSameInstant(VN_ZONE).toLocalDate();

            boolean isInitiator = userId.equals(txn.getInitiatorUserId());
            boolean isCounterparty = userId.equals(txn.getCounterpartyUserId());

            boolean isExpense = isInitiator && (
                    (cfg != null && Boolean.TRUE.equals(cfg.getCountsAsExpenseForInitiator()))
                            || type == TransactionType.WITHDRAW
                            || type == TransactionType.BNPL_PAYMENT
                            || type == TransactionType.BNPL_REPAYMENT
                            || type == TransactionType.FUND_TOPUP
            );

            boolean isIncome = (isCounterparty && cfg != null && Boolean.TRUE.equals(cfg.getCountsAsIncomeForCounterparty()))
                    || (isInitiator && (
                            type == TransactionType.TOPUP
                                    || type == TransactionType.TAILOC_INTEREST
                                    || type == TransactionType.FUND_WITHDRAW
                    ));

            // Check Expense
            if (isExpense) {
                totalExpense += amount;
                if (dailyMap.containsKey(txnDate)) {
                    dailyMap.get(txnDate).expense += amount;
                }

                UUID catId = txnCategoryMap.get(txn.getId());
                ExpenseCategory cat = catId != null ? categoryMap.get(catId) : null;
                String catCode = cat != null ? cat.getCode() : "UNCATEGORIZED";

                CategoryAccumulator acc = categoryMapAccumulator.computeIfAbsent(catCode, k -> {
                    if (cat != null) {
                        return new CategoryAccumulator(cat.getId(), cat.getCode(), cat.getNameVi(), cat.getNameEn(), cat.getIcon());
                    } else {
                        return new CategoryAccumulator(null, "UNCATEGORIZED", "Chưa phân loại", "Uncategorized", "help_outline");
                    }
                });
                acc.amount += amount;
                acc.count++;
            }

            // Check Income
            if (isIncome) {
                totalIncome += amount;
                if (dailyMap.containsKey(txnDate)) {
                    dailyMap.get(txnDate).income += amount;
                }
            }
        }

        final long finalTotalExpense = totalExpense;
        List<CategoryExpenseStat> categoryStats = categoryMapAccumulator.values().stream()
                .map(acc -> {
                    double pct = finalTotalExpense > 0 ? (double) Math.round((acc.amount * 100.0 / finalTotalExpense) * 100.0) / 100.0 : 0.0;
                    return CategoryExpenseStat.builder()
                            .categoryId(acc.id)
                            .code(acc.code)
                            .nameVi(acc.nameVi)
                            .nameEn(acc.nameEn)
                            .icon(acc.icon)
                            .amount(acc.amount)
                            .percentage(pct)
                            .transactionCount(acc.count)
                            .build();
                })
                .sorted(Comparator.comparing(CategoryExpenseStat::amount).reversed())
                .toList();

        List<DailyExpenseStat> dailyStats = dailyMap.entrySet().stream()
                .map(e -> DailyExpenseStat.builder()
                        .date(e.getKey())
                        .expense(e.getValue().expense)
                        .income(e.getValue().income)
                        .build())
                .toList();

        return ExpenseStatsResponse.builder()
                .startDate(from)
                .endDate(to)
                .totalExpense(totalExpense)
                .totalIncome(totalIncome)
                .netCashflow(totalIncome - totalExpense)
                .byCategory(categoryStats)
                .dailyStats(dailyStats)
                .build();
    }

    public long calculateExpenseInPeriod(UUID userId, LocalDate startDate, LocalDate endDate) {
        if (startDate == null || endDate == null) {
            return 0L;
        }
        OffsetDateTime fromUtc = startDate.atStartOfDay(VN_ZONE).toOffsetDateTime();
        OffsetDateTime toUtc = endDate.plusDays(1).atStartOfDay(VN_ZONE).toOffsetDateTime();

        List<Transaction> transactions = transactionRepository.findUserTransactionsInPeriod(
                userId, TransactionStatus.SUCCESS, fromUtc, toUtc);

        Map<String, TxnTypeConfig> typeConfigMap = txnTypeConfigRepository.findAll().stream()
                .collect(Collectors.toMap(TxnTypeConfig::getType, Function.identity(), (a, b) -> a));

        long totalExpense = 0L;
        for (Transaction txn : transactions) {
            String typeStr = txn.getType().name();
            TxnTypeConfig cfg = typeConfigMap.get(typeStr);
            if (userId.equals(txn.getInitiatorUserId()) && cfg != null && Boolean.TRUE.equals(cfg.getCountsAsExpenseForInitiator())) {
                totalExpense += (txn.getAmount() != null ? txn.getAmount() : 0L);
            }
        }
        return totalExpense;
    }

    private void validateDateRange(LocalDate from, LocalDate to) {
        if (from.isAfter(to)) {
            throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Ngày bắt đầu phải trước hoặc bằng ngày kết thúc");
        }
        long days = ChronoUnit.DAYS.between(from, to);
        if (days > MAX_QUERY_DAYS) {
            throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Khoảng thời gian thống kê không được vượt quá 366 ngày");
        }
    }

    private static class CategoryAccumulator {
        UUID id;
        String code;
        String nameVi;
        String nameEn;
        String icon;
        long amount = 0L;
        long count = 0L;

        CategoryAccumulator(UUID id, String code, String nameVi, String nameEn, String icon) {
            this.id = id;
            this.code = code;
            this.nameVi = nameVi;
            this.nameEn = nameEn;
            this.icon = icon;
        }
    }

    private static class DailyAccumulator {
        long expense = 0L;
        long income = 0L;
    }
}
