import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/bnpl_debt_model.dart';
import '../providers/bnpl_provider.dart';

class BnplDebtsScreen extends ConsumerWidget {
  const BnplDebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtsAsync = ref.watch(bnplDebtsProvider);
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Danh Sách Khoản Nợ'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Trong hạn'),
              Tab(text: 'Quá hạn'),
              Tab(text: 'Đã trả'),
            ],
          ),
        ),
        body: debtsAsync.when(
          data: (debts) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);

            final activeDebts = debts.where((d) =>
                !d.isPaid &&
                d.status != 'OVERDUE' &&
                !d.isOverdue &&
                !d.dueDate.isBefore(today)).toList();

            final overdueDebts = debts.where((d) =>
                !d.isPaid &&
                (d.status == 'OVERDUE' || d.isOverdue || d.dueDate.isBefore(today))).toList();

            final paidDebts = debts.where((d) => d.isPaid).toList();

            return TabBarView(
              children: [
                _buildDebtList(activeDebts, currencyFormat, dateFormat, 'Không có khoản nợ trong hạn'),
                _buildDebtList(overdueDebts, currencyFormat, dateFormat, 'Không có khoản nợ quá hạn 🎉', isOverdueTab: true),
                _buildDebtList(paidDebts, currencyFormat, dateFormat, 'Chưa có khoản nợ nào đã tất toán'),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Lỗi tải danh sách nợ: $err')),
        ),
      ),
    );
  }

  Widget _buildDebtList(
    List<BnplDebtModel> list,
    NumberFormat curFmt,
    DateFormat dateFmt,
    String emptyMessage, {
    bool isOverdueTab = false,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Text(emptyMessage, style: const TextStyle(color: Colors.grey)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final debt = list[index];

        return Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isOverdueTab ? const BorderSide(color: Colors.red, width: 1) : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      debt.serviceCode ?? 'Dịch vụ',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      curFmt.format(debt.totalRemaining),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isOverdueTab ? Colors.red : Colors.blue.shade800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Gốc ban đầu: ${curFmt.format(debt.originalAmount)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    if (debt.feeAmount > 0)
                      Text(
                        'Phí trễ hạn: ${curFmt.format(debt.feeAmount - debt.feePaid)}',
                        style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hạn thanh toán: ${dateFmt.format(debt.dueDate)}',
                      style: TextStyle(
                        color: isOverdueTab ? Colors.red : Colors.grey.shade700,
                        fontSize: 13,
                        fontWeight: isOverdueTab ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    if (debt.isPaid)
                      const Chip(
                        label: Text('ĐÃ TẤT TOÁN', style: TextStyle(color: Colors.white, fontSize: 10)),
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
