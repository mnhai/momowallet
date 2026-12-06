import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/savings_provider.dart';
import '../../widgets/mockup_widgets.dart';
import 'open_term_deposit_screen.dart';
import 'tailoc_deposit_withdraw_sheet.dart';
import 'withdraw_savings_screen.dart';

class SavingsDashboardScreen extends ConsumerStatefulWidget {
  const SavingsDashboardScreen({super.key});

  @override
  ConsumerState<SavingsDashboardScreen> createState() => _SavingsDashboardScreenState();
}

class _SavingsDashboardScreenState extends ConsumerState<SavingsDashboardScreen> {
  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  String _productLabel(String code, int termDays) {
    switch (code.toUpperCase()) {
      case 'TERM_1M':
        return '1 tháng';
      case 'TERM_3M':
        return '3 tháng';
      case 'TERM_6M':
        return '6 tháng';
      case 'TERM_12M':
        return '12 tháng';
      default:
        final months = (termDays / 30).round();
        return months > 0 ? '$months tháng' : code;
    }
  }

  String _formatIsoDate(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat('dd/MM/yyyy').format(dt.toLocal());
  }

  int _daysElapsed(String openedAt) {
    final dt = DateTime.tryParse(openedAt);
    if (dt == null) return 0;
    return DateTime.now().difference(dt.toLocal()).inDays.clamp(0, 9999);
  }

  String _formatRate(double rate) {
    final pct = rate * 100;
    return pct % 1 == 0 ? '${pct.toStringAsFixed(0)}%/năm' : '${pct.toStringAsFixed(1)}%/năm';
  }

  @override
  Widget build(BuildContext context) {
    final tailocAsync = ref.watch(tailocOverviewProvider);
    final depositsAsync = ref.watch(termDepositsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Tiết kiệm',
        onBack: () => Navigator.of(context).pop(),
        rightAction: MockupDotsAction(
          onTap: () {
            ref.invalidate(tailocOverviewProvider);
            ref.invalidate(termDepositsProvider);
          },
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tailocOverviewProvider);
            ref.invalidate(termDepositsProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero card Ví Tài Lộc (.hero)
                MockupHeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Ví Tài Lộc',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.onAccent,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tailocAsync.when(
                                data: (t) => _formatRate(t.annualRate),
                                loading: () => '1%/năm',
                                error: (_, __) => '1%/năm',
                              ),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.onAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      tailocAsync.when(
                        data: (tailoc) => Text(
                          '${currencyFormatter.format(tailoc.balance)}đ',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.onAccent,
                          ),
                        ),
                        loading: () => const Text(
                          '...',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: AppTheme.onAccent),
                        ),
                        error: (_, __) => const Text(
                          '--',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: AppTheme.onAccent),
                        ),
                      ),
                      const SizedBox(height: 2),
                      tailocAsync.when(
                        data: (tailoc) => Text(
                          'Lãi tích lũy ${currencyFormatter.format(tailoc.accruedInterestUncredited.round())}đ · Ước tính hôm nay +${currencyFormatter.format(tailoc.estimatedTodayInterest)}đ',
                          style: const TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                        loading: () => const Text(
                          'Đang tải thông tin lãi suất...',
                          style: TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                        error: (_, __) => const Text(
                          'Không tải được thông tin Ví Tài Lộc',
                          style: TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // 2 Secondary Buttons: Gửi vào · Rút ra
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => const TailocDepositWithdrawSheet(isDeposit: true),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.onAccent,
                                side: const BorderSide(color: Colors.white60, width: 0.8),
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Gửi vào', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => const TailocDepositWithdrawSheet(isDeposit: false),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.onAccent,
                                side: const BorderSide(color: Colors.white60, width: 0.8),
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Rút ra', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Section: Khoản kỳ hạn
                const MockupSectionTitle(title: 'Khoản kỳ hạn'),
                const SizedBox(height: 4),

                // Term Deposit Items (.rw)
                depositsAsync.when(
                  data: (deposits) {
                    if (deposits.isEmpty) {
                      return const MockupCard(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        child: Text(
                          'Chưa có sổ tiết kiệm kỳ hạn nào',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      );
                    }
                    return Column(
                      children: deposits.map((d) {
                        final isNearMaturity = d.status == 'MATURING_SOON';
                        final termLabel = _productLabel(d.productCode, d.termDays);
                        final formattedMaturity = _formatIsoDate(d.maturityDate);
                        final depositTitle = '${currencyFormatter.format(d.principalRemaining)}đ · $termLabel';
                        return MockupListRow(
                          icon: Icons.lock_outline,
                          title: depositTitle,
                          subtitle: '${(d.annualRate * 100).toStringAsFixed(1)}%/năm · đến $formattedMaturity',
                          trailing: MockupStatusPill(
                            text: d.displayStatus.isNotEmpty
                                ? d.displayStatus
                                : (isNearMaturity ? 'Sắp đến hạn' : 'Đang gửi'),
                            type: isNearMaturity ? MockupPillType.wn : MockupPillType.ok,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WithdrawSavingsScreen(
                                  depositId: d.id,
                                  depositTitle: depositTitle,
                                  depositDays: _daysElapsed(d.openedAt),
                                  currentAmount: d.principalRemaining,
                                  annualRate: d.annualRate,
                                  earlyWithdrawRate: d.earlyWithdrawRate,
                                  maturityDate: formattedMaturity,
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (_, __) => MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text(
                          'Không thể tải danh sách sổ tiết kiệm',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                        ),
                        const SizedBox(height: 8),
                        MockupSecondaryButton(
                          label: 'Thử lại',
                          onPressed: () => ref.invalidate(termDepositsProvider),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Primary CTA: Mở sổ tiết kiệm mới (.bt)
                MockupPrimaryButton(
                  label: 'Mở sổ tiết kiệm mới',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OpenTermDepositScreen()),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
