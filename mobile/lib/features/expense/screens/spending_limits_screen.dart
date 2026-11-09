import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/spending_limit.dart';
import '../providers/expense_provider.dart';
import 'set_spending_limit_screen.dart';

class SpendingLimitsScreen extends ConsumerWidget {
  const SpendingLimitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limitsAsync = ref.watch(spendingLimitsProvider);
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hạn mức chi tiêu'),
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(spendingLimitsProvider.notifier).loadLimits();
        },
        child: limitsAsync.when(
          data: (limits) {
            final activeLimits = limits.where((l) => l.status == 'ACTIVE').toList();

            if (activeLimits.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shield_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      const Text(
                        'Chưa có hạn mức chi tiêu nào',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Thiết lập hạn mức giúp bạn kiểm soát ngân sách chi tiêu và nhận cảnh báo khi chạm ngưỡng 80% hoặc 100%.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Thiết lập hạn mức mới'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SetSpendingLimitScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: activeLimits.length,
              itemBuilder: (context, index) {
                final limit = activeLimits[index];
                final pct = limit.percentage;
                final isWarning = pct >= 80.0 && pct < 100.0;
                final isExceeded = pct >= 100.0;

                Color progressColor = Colors.blue;
                if (isExceeded) {
                  progressColor = Colors.red;
                } else if (isWarning) {
                  progressColor = Colors.orange;
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _formatPeriodType(limit.periodType),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${limit.startDate} - ${limit.endDate}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) async {
                                if (val == 'edit') {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SetSpendingLimitScreen(existingLimit: limit),
                                    ),
                                  );
                                } else if (val == 'delete') {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Hủy hạn mức?'),
                                      content: const Text('Bạn có chắc chắn muốn hủy hạn mức chi tiêu này?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bỏ qua')),
                                        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hủy hạn mức', style: TextStyle(color: Colors.red))),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    ref.read(spendingLimitsProvider.notifier).deleteLimit(limit.id);
                                  }
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                                const PopupMenuItem(value: 'delete', child: Text('Hủy hạn mức', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Đã chi: ${currencyFormatter.format(limit.spentInPeriod)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              'Hạn mức: ${currencyFormatter.format(limit.amount)}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (pct / 100.0).clamp(0.0, 1.0),
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${pct.toStringAsFixed(1)}% đã sử dụng',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: progressColor),
                            ),
                            Text(
                              'Còn lại: ${currencyFormatter.format(limit.remainingAmount)}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                        if (isWarning || isExceeded) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isExceeded ? Colors.red.shade50 : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: isExceeded ? Colors.red.shade700 : Colors.orange.shade800,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    isExceeded
                                        ? 'Cảnh báo: Bạn đã vượt quá hạn mức chi tiêu!'
                                        : 'Cảnh báo: Bạn đã chạm 80% hạn mức chi tiêu!',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isExceeded ? Colors.red.shade700 : Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Lỗi: $err')),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Thêm hạn mức'),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SetSpendingLimitScreen()),
          );
        },
      ),
    );
  }

  String _formatPeriodType(String type) {
    return switch (type) {
      'WEEK' => 'Hàng tuần',
      'MONTH' => 'Hàng tháng',
      'CUSTOM' => 'Tùy chỉnh',
      _ => type,
    };
  }
}
