import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/expense_stats.dart';
import '../providers/expense_provider.dart';
import 'spending_limits_screen.dart';

class SpendingStatsScreen extends ConsumerStatefulWidget {
  const SpendingStatsScreen({super.key});

  @override
  ConsumerState<SpendingStatsScreen> createState() => _SpendingStatsScreenState();
}

class _SpendingStatsScreenState extends ConsumerState<SpendingStatsScreen> {
  int _selectedFilterIndex = 0; // 0: Tháng này, 1: Tuần này, 2: Tùy chỉnh
  DateTime _startDate = DateTime.now().subtract(Duration(days: DateTime.now().day - 1));
  DateTime _endDate = DateTime.now();

  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  IconData _getIconData(String? iconName) {
    return switch (iconName) {
      'fastfood' => Icons.fastfood,
      'directions_car' => Icons.directions_car,
      'shopping_bag' => Icons.shopping_bag,
      'receipt_long' => Icons.receipt_long,
      'movie' => Icons.movie,
      'medical_services' => Icons.medical_services,
      'school' => Icons.school,
      'family_restroom' => Icons.family_restroom,
      'more_horiz' => Icons.more_horiz,
      _ => Icons.category,
    };
  }

  void _onFilterChanged(int index) {
    setState(() {
      _selectedFilterIndex = index;
      final now = DateTime.now();
      if (index == 0) {
        // Tháng này
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = now;
      } else if (index == 1) {
        // Tuần này
        final weekday = now.weekday;
        _startDate = now.subtract(Duration(days: weekday - 1));
        _endDate = now;
      }
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (picked != null) {
      setState(() {
        _selectedFilterIndex = 2;
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fromStr = DateFormat('yyyy-MM-dd').format(_startDate);
    final toStr = DateFormat('yyyy-MM-dd').format(_endDate);

    final statsAsync = ref.watch(expenseStatsProvider(StatsDateRange(from: fromStr, to: toStr)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thống kê chi tiêu'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Hạn mức chi tiêu',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SpendingLimitsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(expenseStatsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Filter Pills
            Row(
              children: [
                _buildFilterChip('Tháng này', 0),
                const SizedBox(width: 8),
                _buildFilterChip('Tuần này', 1),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.date_range, size: 16),
                  label: Text(_selectedFilterIndex == 2
                      ? '${DateFormat('dd/MM').format(_startDate)} - ${DateFormat('dd/MM').format(_endDate)}'
                      : 'Tùy chọn'),
                  backgroundColor: _selectedFilterIndex == 2 ? Colors.blue.shade50 : null,
                  onPressed: _pickDateRange,
                ),
              ],
            ),
            const SizedBox(height: 16),

            statsAsync.when(
              data: (stats) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overview Card
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatItem('Tổng chi tiêu', stats.totalExpense, Colors.red.shade700),
                            Container(width: 1, height: 40, color: Colors.grey.shade300),
                            _buildStatItem('Tổng thu nhập', stats.totalIncome, Colors.green.shade700),
                          ],
                        ),
                        const Divider(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Chênh lệch thu - chi', style: TextStyle(color: Colors.grey)),
                            Text(
                              '${stats.netCashflow >= 0 ? '+' : ''}${currencyFormatter.format(stats.netCashflow)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: stats.netCashflow >= 0 ? Colors.green.shade700 : Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ),
                  const SizedBox(height: 24),

                  // Categories breakdown
                  const Text(
                    'Chi tiêu theo danh mục',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (stats.byCategory.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('Chưa có dữ liệu chi tiêu trong kỳ này')),
                    )
                  else
                    ...stats.byCategory.map((cat) => _buildCategoryRow(cat, stats.totalExpense)),

                  const SizedBox(height: 24),
                  // Button navigate to Spending Limits
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.shield_outlined),
                      label: const Text('Quản lý hạn mức chi tiêu'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SpendingLimitsScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 8),
                      Text('Không thể tải thống kê: $err'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilterIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _onFilterChanged(index),
    );
  }

  Widget _buildStatItem(String title, int amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Text(
          currencyFormatter.format(amount),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildCategoryRow(CategoryExpenseStatModel cat, int totalExpense) {
    final pct = cat.percentage;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.blue.shade50,
                child: Icon(_getIconData(cat.icon), size: 18, color: Colors.blue.shade700),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cat.nameVi, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '${cat.transactionCount} giao dịch (${pct.toStringAsFixed(1)}%)',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              Text(
                currencyFormatter.format(cat.amount),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: totalExpense > 0 ? (cat.amount / totalExpense) : 0,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
