import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/transaction.dart';
import '../../../providers/transaction_provider.dart';
import '../../../screens/transaction/transaction_detail_screen.dart';
import '../../../widgets/mockup_widgets.dart';
import '../../../widgets/skeleton_widgets.dart';
import '../models/expense_stats.dart';
import '../providers/expense_provider.dart';
import 'spending_limits_screen.dart';

class SpendingStatsScreen extends ConsumerStatefulWidget {
  final bool isStandalone;

  const SpendingStatsScreen({super.key, this.isStandalone = false});

  @override
  ConsumerState<SpendingStatsScreen> createState() => _SpendingStatsScreenState();
}

class _SpendingStatsScreenState extends ConsumerState<SpendingStatsScreen> {
  static const List<Color> _chartPalette = [
    AppTheme.fillAccent,
    AppTheme.textSuccess,
    AppTheme.textWarning,
    AppTheme.textDanger,
    Color(0xFF6D4EC9),
    Color(0xFF0E9F8B),
  ];

  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  int? _selectedBarIndex;
  String? _selectedCategoryCode;
  String _tableFlowFilter = 'ALL'; // ALL, EXPENSE, INCOME

  final NumberFormat _currencyFormatter = NumberFormat('#,###', 'vi_VN');

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final txState = ref.read(transactionsProvider);
      if (txState.transactions.isEmpty && !txState.isLoading) {
        ref.read(transactionsProvider.notifier).fetchTransactions();
      }
    });
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
      _selectedBarIndex = null;
      _selectedCategoryCode = null;
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
      _selectedBarIndex = null;
      _selectedCategoryCode = null;
    });
  }

  String _formatCompactCurrency(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      final millions = abs / 1000000;
      return '$sign${millions.toStringAsFixed(millions >= 10 ? 1 : 2)}tr';
    }
    if (abs >= 1000) {
      return '$sign${(abs / 1000).round()}k';
    }
    return '$sign$absđ';
  }

  String _formatFullCurrency(int amount) {
    return '${_currencyFormatter.format(amount)} đ';
  }

  List<DailyExpenseStatModel> _extractDisplayDailyStats(ExpenseStatsModel stats) {
    if (stats.dailyStats.isEmpty) return const [];
    final activeDays =
        stats.dailyStats.where((d) => d.income > 0 || d.expense > 0).toList();
    if (activeDays.isEmpty) return const [];
    if (activeDays.length <= 7) return activeDays;
    return activeDays.sublist(activeDays.length - 7);
  }

  List<_TableTxEntry> _resolveTableEntries(List<TransactionModel> realTransactions) {
    final monthMatches = realTransactions.where((tx) {
      final dt = tx.createdAt?.toLocal();
      if (dt == null) return false;
      return dt.year == _currentMonth.year && dt.month == _currentMonth.month;
    }).toList();

    return monthMatches.map((tx) {
      final code = tx.category?.code ?? 'UNCATEGORIZED';
      final label = tx.category?.nameVi ?? 'Chưa phân loại';
      return _TableTxEntry(
        categoryCode: code,
        categoryLabel: label,
        tx: tx,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final firstDate = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDate = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final fromStr = DateFormat('yyyy-MM-dd').format(firstDate);
    final toStr = DateFormat('yyyy-MM-dd').format(lastDate);

    final statsRange = StatsDateRange(from: fromStr, to: toStr);
    final statsAsync = ref.watch(expenseStatsProvider(statsRange));
    final txState = ref.watch(transactionsProvider);
    final monthLabel = 'Tháng ${_currentMonth.month}/${_currentMonth.year}';

    final stats = statsAsync.valueOrNull;
    final isLoadingStats = statsAsync.isLoading && stats == null;
    final hasErrorStats = statsAsync.hasError && stats == null;

    final dailyStats = stats != null ? _extractDisplayDailyStats(stats) : <DailyExpenseStatModel>[];
    final categories = stats?.byCategory ?? <CategoryExpenseStatModel>[];
    final totalCategoryAmount = categories.fold<int>(0, (sum, c) => sum + c.amount);

    final allEntries = _resolveTableEntries(txState.transactions);
    final filteredEntries = allEntries.where((entry) {
      final isIncome = entry.tx.isIncome;
      if (_tableFlowFilter == 'INCOME' && !isIncome) return false;
      if (_tableFlowFilter == 'EXPENSE' && isIncome) return false;
      if (_selectedCategoryCode != null && entry.categoryCode != _selectedCategoryCode) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: widget.isStandalone
          ? MockupHeader(
              title: 'Thống kê chi tiêu',
              onBack: () => Navigator.of(context).pop(),
              rightAction: IconButton(
                icon: const Icon(Icons.tune, size: 20, color: AppTheme.textSecondary),
                tooltip: 'Hạn mức chi tiêu',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SpendingLimitsScreen()),
                  );
                },
              ),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(expenseStatsProvider);
            await ref.read(transactionsProvider.notifier).fetchTransactions();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isStandalone) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Thống kê chi tiêu',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.tune, size: 20, color: AppTheme.textSecondary),
                        tooltip: 'Hạn mức chi tiêu',
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SpendingLimitsScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ],

                // Month Switcher
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: _previousMonth,
                      tooltip: 'Tháng trước',
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      icon: const Icon(Icons.chevron_left, size: 22, color: AppTheme.textSecondary),
                    ),
                    Text(
                      monthLabel,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: _nextMonth,
                      tooltip: 'Tháng sau',
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      icon: const Icon(Icons.chevron_right, size: 22, color: AppTheme.textSecondary),
                    ),
                  ],
                ),

                if (statsAsync.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),

                const SizedBox(height: 8),

                if (hasErrorStats)
                  MockupCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text(
                          'Không thể tải dữ liệu thống kê tháng này.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                        ),
                        const SizedBox(height: 8),
                        MockupSecondaryButton(
                          label: 'Thử lại',
                          onPressed: () => ref.invalidate(expenseStatsProvider(statsRange)),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // 1. Overview 3-Metric Card: Thu / Chi / Chênh lệch
                  _buildSummaryCard(
                    isLoading: isLoadingStats,
                    income: stats?.totalIncome ?? 0,
                    expense: stats?.totalExpense ?? 0,
                    net: stats?.netCashflow ?? 0,
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 14, color: AppTheme.textMuted),
                      SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Tổng Chi gồm chuyển tiền, thanh toán, nạp quỹ và rút về ngân hàng. Hạn mức chi tiêu chỉ tính chi tiêu (không gồm rút về ngân hàng).',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 2. Bar Chart Card: Xu hướng Thu / Chi
                  const MockupSectionTitle(title: 'Xu hướng Thu / Chi theo ngày'),
                  _buildBarChartCard(dailyStats, isLoading: isLoadingStats),

                  const SizedBox(height: 12),

                  // 3. Donut Chart + Category Breakdown
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const MockupSectionTitle(title: 'Cơ cấu theo danh mục'),
                      if (_selectedCategoryCode != null)
                        TextButton(
                          onPressed: () => setState(() => _selectedCategoryCode = null),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Bỏ lọc danh mục',
                            style: TextStyle(fontSize: 11, color: AppTheme.textAccent),
                          ),
                        ),
                    ],
                  ),
                  _buildDonutAndCategoryCard(
                    categories: categories,
                    totalAmount: totalCategoryAmount > 0
                        ? totalCategoryAmount
                        : (stats?.totalExpense ?? 0),
                    isLoading: isLoadingStats,
                  ),
                ],

                const SizedBox(height: 12),

                // 4. Multi-column Transaction Table
                const MockupSectionTitle(title: 'Bảng chi tiết giao dịch'),
                _buildTransactionTableCard(filteredEntries),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required bool isLoading,
    required int income,
    required int expense,
    required int net,
  }) {
    final netPrefix = net > 0 ? '+' : (net < 0 ? '-' : '');
    final netColor = net >= 0 ? AppTheme.textSuccess : AppTheme.textDanger;

    return MockupCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              label: 'Tổng Thu',
              value: isLoading ? '--' : _formatCompactCurrency(income),
              color: AppTheme.textSuccess,
            ),
          ),
          Container(width: 0.5, height: 30, color: AppTheme.borderStrong),
          Expanded(
            child: _SummaryMetric(
              label: 'Tổng Chi',
              value: isLoading ? '--' : _formatCompactCurrency(expense),
              color: AppTheme.textDanger,
            ),
          ),
          Container(width: 0.5, height: 30, color: AppTheme.borderStrong),
          Expanded(
            child: _SummaryMetric(
              label: 'Chênh lệch',
              value: isLoading ? '--' : '$netPrefix${_formatCompactCurrency(net.abs())}',
              color: netColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard(
    List<DailyExpenseStatModel> dailyStats, {
    required bool isLoading,
  }) {
    if (isLoading) {
      return const SkeletonCard(height: 165);
    }

    if (dailyStats.isEmpty) {
      return const MockupCard(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: Center(
          child: Text(
            'Chưa có biến động Thu / Chi trong tháng này',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
        ),
      );
    }

    final activeIdx = (_selectedBarIndex != null && _selectedBarIndex! < dailyStats.length)
        ? _selectedBarIndex!
        : dailyStats.length - 1;
    final activeStat = dailyStats[activeIdx];

    String formatDay(String raw) {
      final dt = DateTime.tryParse(raw);
      if (dt != null) return DateFormat('dd/MM').format(dt);
      return raw.length >= 5 ? raw.substring(raw.length - 5) : raw;
    }

    return MockupCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  _LegendDot(color: AppTheme.textSuccess, label: 'Thu'),
                  SizedBox(width: 10),
                  _LegendDot(color: AppTheme.textDanger, label: 'Chi'),
                ],
              ),
              Flexible(
                child: Text(
                  '${formatDay(activeStat.date)}: +${_formatCompactCurrency(activeStat.income)} / -${_formatCompactCurrency(activeStat.expense)}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                onTapDown: (details) {
                  final slotWidth = constraints.maxWidth / dailyStats.length;
                  final idx = (details.localPosition.dx / slotWidth)
                      .floor()
                      .clamp(0, dailyStats.length - 1);
                  setState(() => _selectedBarIndex = idx);
                },
                child: SizedBox(
                  height: 140,
                  width: constraints.maxWidth,
                  child: CustomPaint(
                    painter: _IncomeExpenseBarChartPainter(
                      data: dailyStats,
                      selectedIndex: activeIdx,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(dailyStats.length, (i) {
              final isSelected = i == activeIdx;
              return Expanded(
                child: Text(
                  formatDay(dailyStats[i].date),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppTheme.textAccent : AppTheme.textMuted,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutAndCategoryCard({
    required List<CategoryExpenseStatModel> categories,
    required int totalAmount,
    required bool isLoading,
  }) {
    if (isLoading) {
      return const SkeletonCard(height: 165);
    }

    if (categories.isEmpty) {
      return const MockupCard(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: Center(
          child: Text(
            'Chưa có khoản chi tiêu nào trong tháng này',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
        ),
      );
    }

    CategoryExpenseStatModel? activeCat;
    if (_selectedCategoryCode != null) {
      for (final c in categories) {
        if (c.code == _selectedCategoryCode) {
          activeCat = c;
          break;
        }
      }
    }

    return MockupCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              // Donut Chart
              SizedBox(
                width: 118,
                height: 118,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(118, 118),
                      painter: _CategoryDonutChartPainter(
                        categories: categories,
                        palette: _chartPalette,
                        selectedCode: _selectedCategoryCode,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            activeCat?.nameVi ?? 'Tổng chi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            _formatCompactCurrency(activeCat?.amount ?? totalAmount),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Interactive Category Legend
              Expanded(
                child: Column(
                  children: List.generate(categories.length, (i) {
                    final cat = categories[i];
                    final color = _chartPalette[i % _chartPalette.length];
                    final isSelected = _selectedCategoryCode == cat.code;
                    final pct = totalAmount > 0 ? (cat.amount / totalAmount * 100) : cat.percentage;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategoryCode = isSelected ? null : cat.code;
                        });
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.bgAccent : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                cat.nameVi,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '${pct.toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppTheme.border),

          // Detailed progress rows (tappable)
          ...List.generate(categories.length, (i) {
            final cat = categories[i];
            final color = _chartPalette[i % _chartPalette.length];
            final progress = totalAmount > 0 ? (cat.amount / totalAmount).clamp(0.0, 1.0) : 0.0;
            final isSelected = _selectedCategoryCode == cat.code;
            return InkWell(
              onTap: () {
                setState(() {
                  _selectedCategoryCode = isSelected ? null : cat.code;
                });
              },
              child: Padding(
                padding: EdgeInsets.only(bottom: i == categories.length - 1 ? 0 : 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          cat.nameVi,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected ? AppTheme.textAccent : AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          '${_formatFullCurrency(cat.amount)} (${(progress * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: AppTheme.surface1,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (categories.any((c) => c.code == 'UNCATEGORIZED')) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 14, color: AppTheme.textAccent),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Chạm vào giao dịch bên dưới để gán danh mục chi tiêu.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionTableCard(List<_TableTxEntry> entries) {
    final totalFiltered = entries.fold<int>(0, (sum, e) {
      return sum + (e.tx.isIncome ? e.tx.amount : -e.tx.amount);
    });

    return MockupCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter chips row
          Row(
            children: [
              _buildFilterChip('Tất cả', 'ALL'),
              const SizedBox(width: 6),
              _buildFilterChip('Chi', 'EXPENSE'),
              const SizedBox(width: 6),
              _buildFilterChip('Thu', 'INCOME'),
              const Spacer(),
              Text(
                '${entries.length} GD',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            decoration: BoxDecoration(
              color: AppTheme.surface1,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Ngày',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Giao dịch',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Loại',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Số tiền',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Không có giao dịch trong tháng / bộ lọc này',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              ),
            )
          else
            ...entries.map((entry) {
              final tx = entry.tx;
              final isIncome = tx.isIncome;
              final dateStr = tx.createdAt != null
                  ? DateFormat('dd/MM').format(tx.createdAt!.toLocal())
                  : '--/--';
              final title = tx.counterpartyInfo?.name ?? tx.note ?? entry.categoryLabel;
              final typeShort = switch (tx.type.toUpperCase()) {
                'TOPUP' => 'Nạp',
                'WITHDRAW' => 'Rút',
                _ => 'Chuyển',
              };
              final statusColor = switch (tx.status.toUpperCase()) {
                'SUCCESS' => AppTheme.textSuccess,
                'PENDING' => AppTheme.textWarning,
                _ => AppTheme.textDanger,
              };

              return InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TransactionDetailScreen(transaction: tx),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          dateStr,
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              entry.categoryLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                typeShort,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${isIncome ? '+' : '-'}${_formatCompactCurrency(tx.amount)}',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isIncome ? AppTheme.textSuccess : AppTheme.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

          if (entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tổng dòng tiền ròng (bộ lọc)',
                  style: TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                ),
                Text(
                  '${totalFiltered >= 0 ? '+' : '-'}${_formatFullCurrency(totalFiltered.abs())}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: totalFiltered >= 0 ? AppTheme.textSuccess : AppTheme.textDanger,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _tableFlowFilter == value;
    return MockupChip(
      label: label,
      isSelected: isSelected,
      onTap: () => setState(() => _tableFlowFilter = value),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}

class _TableTxEntry {
  final String categoryCode;
  final String categoryLabel;
  final TransactionModel tx;

  _TableTxEntry({
    required this.categoryCode,
    required this.categoryLabel,
    required this.tx,
  });
}

class _IncomeExpenseBarChartPainter extends CustomPainter {
  final List<DailyExpenseStatModel> data;
  final int selectedIndex;

  _IncomeExpenseBarChartPainter({
    required this.data,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    int maxVal = 1;
    for (final d in data) {
      if (d.income > maxVal) maxVal = d.income;
      if (d.expense > maxVal) maxVal = d.expense;
    }

    final gridPaint = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 0.75;

    const gridLines = 3;
    for (int i = 0; i <= gridLines; i++) {
      final y = size.height - (size.height * i / gridLines);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / data.length;
    final barWidth = (slotWidth * 0.28).clamp(5.0, 12.0);
    const barGap = 3.0;

    for (int i = 0; i < data.length; i++) {
      final d = data[i];
      final isSelected = i == selectedIndex;

      if (isSelected) {
        final highlightPaint = Paint()..color = AppTheme.bgAccent.withValues(alpha: 0.45);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(i * slotWidth + 2, 0, slotWidth - 4, size.height),
            const Radius.circular(6),
          ),
          highlightPaint,
        );
      }

      final centerX = i * slotWidth + slotWidth / 2;
      final incomeHeight = (d.income / maxVal) * (size.height - 8);
      final expenseHeight = (d.expense / maxVal) * (size.height - 8);

      final incomePaint = Paint()
        ..color = isSelected
            ? AppTheme.textSuccess
            : AppTheme.textSuccess.withValues(alpha: 0.72);
      final expensePaint = Paint()
        ..color = isSelected
            ? AppTheme.textDanger
            : AppTheme.textDanger.withValues(alpha: 0.72);

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            centerX - barWidth - barGap / 2,
            size.height - incomeHeight,
            barWidth,
            incomeHeight,
          ),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        incomePaint,
      );

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            centerX + barGap / 2,
            size.height - expenseHeight,
            barWidth,
            expenseHeight,
          ),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        expensePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IncomeExpenseBarChartPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.selectedIndex != selectedIndex;
  }
}

class _CategoryDonutChartPainter extends CustomPainter {
  final List<CategoryExpenseStatModel> categories;
  final List<Color> palette;
  final String? selectedCode;

  _CategoryDonutChartPainter({
    required this.categories,
    required this.palette,
    this.selectedCode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = categories.fold<int>(0, (sum, c) => sum + c.amount);
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 18.0;

    double startAngle = -math.pi / 2;
    const gapAngle = 0.03;

    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      final sweepAngle = ((cat.amount / total) * (2 * math.pi)) - gapAngle;
      if (sweepAngle <= 0) continue;

      final isSelected = selectedCode == cat.code;
      final isDimmed = selectedCode != null && !isSelected;

      final paint = Paint()
        ..color = palette[i % palette.length].withValues(alpha: isDimmed ? 0.3 : 1.0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? strokeWidth + 4 : strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutChartPainter oldDelegate) {
    return oldDelegate.categories != categories || oldDelegate.selectedCode != selectedCode;
  }
}
