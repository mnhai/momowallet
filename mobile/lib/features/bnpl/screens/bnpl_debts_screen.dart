import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_formatter.dart';
import '../../../widgets/mockup_widgets.dart';
import '../models/bnpl_debt_model.dart';
import '../providers/bnpl_provider.dart';
import 'bnpl_repayment_screen.dart';

class BnplDebtsScreen extends ConsumerWidget {
  const BnplDebtsScreen({super.key});

  String _serviceLabel(String? code) {
    switch (code) {
      case 'INTERNAL_TRANSFER':
        return 'Chuyển tiền ví nội bộ';
      case 'EVN_ELECTRICITY':
        return 'Thanh toán tiền điện EVN';
      case 'PHONE_TOPUP':
        return 'Nạp thẻ điện thoại';
      case 'WATER_BILL':
        return 'Thanh toán tiền nước';
      case 'INTERNET_BILL':
        return 'Thanh toán cước Internet';
      default:
        return code ?? 'Giao dịch BNPL';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtsAsync = ref.watch(bnplDebtsProvider);
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppTheme.surface2,
        appBar: AppBar(
          toolbarHeight: 48,
          backgroundColor: AppTheme.surface2,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, size: 21, color: AppTheme.textSecondary),
            tooltip: 'Quay lại',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Danh sách khoản nợ'),
          bottom: const TabBar(
            labelColor: AppTheme.textAccent,
            unselectedLabelColor: AppTheme.textSecondary,
            indicatorColor: AppTheme.fillAccent,
            dividerColor: AppTheme.border,
            dividerHeight: 0.5,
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

            final activeDebts = debts
                .where((d) =>
                    !d.isPaid &&
                    d.status != 'OVERDUE' &&
                    !d.isOverdue &&
                    !d.dueDate.isBefore(today))
                .toList();

            final overdueDebts = debts
                .where((d) =>
                    !d.isPaid &&
                    (d.status == 'OVERDUE' || d.isOverdue || d.dueDate.isBefore(today)))
                .toList();

            final paidDebts = debts.where((d) => d.isPaid).toList();

            return TabBarView(
              children: [
                _buildDebtList(
                  context,
                  ref,
                  activeDebts,
                  currencyFormat,
                  dateFormat,
                  'Không có khoản nợ trong hạn',
                ),
                _buildDebtList(
                  context,
                  ref,
                  overdueDebts,
                  currencyFormat,
                  dateFormat,
                  'Không có khoản nợ quá hạn',
                  isOverdueTab: true,
                ),
                _buildDebtList(
                  context,
                  ref,
                  paidDebts,
                  currencyFormat,
                  dateFormat,
                  'Chưa có khoản nợ nào đã tất toán',
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Không thể tải danh sách khoản nợ.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textDanger),
                  ),
                  const SizedBox(height: 10),
                  MockupSecondaryButton(
                    label: 'Thử lại',
                    onPressed: () => ref.invalidate(bnplDebtsProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDebtList(
    BuildContext context,
    WidgetRef ref,
    List<BnplDebtModel> list,
    NumberFormat curFmt,
    DateFormat dateFmt,
    String emptyMessage, {
    bool isOverdueTab = false,
  }) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(bnplDebtsProvider);
      },
      child: list.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                Center(
                  child: Text(
                    emptyMessage,
                    style: const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final debt = list[index];
                return MockupCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _serviceLabel(debt.serviceCode),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppFormatter.vnd(debt.totalRemaining),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: isOverdueTab ? AppTheme.textDanger : AppTheme.textAccent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Gốc ban đầu: ${AppFormatter.vnd(debt.originalAmount)}',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                          ),
                          if (debt.feeAmount > 0)
                            Text(
                              'Phí trễ: ${AppFormatter.vnd(debt.feeAmount - debt.feePaid)}',
                              style: const TextStyle(
                                color: AppTheme.textDanger,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Hạn thanh toán: ${dateFmt.format(debt.dueDate)}',
                            style: TextStyle(
                              color: isOverdueTab ? AppTheme.textDanger : AppTheme.textMuted,
                              fontSize: 12,
                              fontWeight: isOverdueTab ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          if (debt.isPaid)
                            const MockupStatusPill(text: 'Đã tất toán', type: MockupPillType.ok),
                        ],
                      ),
                      if (!debt.isPaid) ...[
                        const Divider(height: 18, color: AppTheme.border),
                        Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            height: 38,
                            child: ElevatedButton(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BnplRepaymentScreen(initialMethod: 'DUE'),
                                  ),
                                );
                                ref.invalidate(bnplDebtsProvider);
                                ref.invalidate(bnplProfileProvider);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isOverdueTab ? AppTheme.textDanger : AppTheme.fillAccent,
                                foregroundColor: AppTheme.onAccent,
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Thanh toán ngay',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
