import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../screens/transaction/transfer_screen.dart';
import '../../../widgets/mockup_widgets.dart';
import '../models/bnpl_debt_model.dart';
import '../models/bnpl_profile_model.dart';
import '../providers/bnpl_provider.dart';
import 'bnpl_debts_screen.dart';
import 'bnpl_register_screen.dart';
import 'bnpl_repayment_screen.dart';

class BnplDashboardScreen extends ConsumerWidget {
  const BnplDashboardScreen({super.key});

  bool _isNotFoundError(Object err) {
    if (err is DioException) {
      final status = err.response?.statusCode;
      final code = (err.response?.data is Map && err.response?.data['error'] is Map)
          ? err.response?.data['error']['code']?.toString()
          : null;
      return status == 404 || code == 'BNPL_PROFILE_NOT_FOUND';
    }
    return err.toString().contains('BNPL_PROFILE_NOT_FOUND');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(bnplProfileProvider);
    final debtsAsync = ref.watch(bnplDebtsProvider);
    final currencyFormatter = NumberFormat('#,###', 'vi_VN');
    final dateFormatter = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Ví trả sau',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bnplProfileProvider);
            ref.invalidate(bnplDebtsProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: profileAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (err, _) {
                if (_isNotFoundError(err)) {
                  return _buildNotRegisteredState(context);
                }
                return MockupCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const Text(
                        'Không thể tải thông tin Ví trả sau.',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.textDanger),
                      ),
                      const SizedBox(height: 10),
                      MockupSecondaryButton(
                        label: 'Thử lại',
                        onPressed: () {
                          ref.invalidate(bnplProfileProvider);
                          ref.invalidate(bnplDebtsProvider);
                        },
                      ),
                    ],
                  ),
                );
              },
              data: (profile) {
                final debts = debtsAsync.valueOrNull ?? const <BnplDebtModel>[];
                return _buildDashboardContent(
                  context: context,
                  profile: profile,
                  debts: debts,
                  currencyFormatter: currencyFormatter,
                  dateFormatter: dateFormatter,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotRegisteredState(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MockupHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ví trả sau (BNPL)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onAccent,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Kích hoạt để nhận hạn mức 2.000.000đ và dùng khi chuyển khoản ví nội bộ.',
                style: TextStyle(fontSize: 11.5, color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MockupPrimaryButton(
          label: 'Kích hoạt ngay',
          icon: Icons.bolt_rounded,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BnplRegisterScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDashboardContent({
    required BuildContext context,
    required BnplProfileModel profile,
    required List<BnplDebtModel> debts,
    required NumberFormat currencyFormatter,
    required DateFormat dateFormatter,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final openDebts = debts.where((d) => !d.isPaid && d.totalRemaining > 0).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final int totalDebt = openDebts.isNotEmpty
        ? openDebts.fold<int>(0, (sum, d) => sum + d.totalRemaining)
        : profile.usedLimit;

    final bool hasOverdue = openDebts.any(
      (d) => d.status == 'OVERDUE' || d.isOverdue || d.dueDate.isBefore(today),
    );

    int dueDebt = openDebts
        .where((d) => d.status == 'OVERDUE' || d.isOverdue || !d.dueDate.isAfter(today))
        .fold<int>(0, (sum, d) => sum + d.totalRemaining);
    if (dueDebt == 0 && openDebts.isNotEmpty) {
      dueDebt = openDebts.first.totalRemaining;
    }

    final double progress = profile.creditLimit > 0
        ? (profile.availableLimit / profile.creditLimit).clamp(0.0, 1.0)
        : 0.0;

    final BnplDebtModel? nearestDebt = openDebts.isNotEmpty ? openDebts.first : null;
    String? warningMessage;
    if (nearestDebt != null) {
      final diffDays = nearestDebt.dueDate.difference(today).inDays;
      final dueDateStr = dateFormatter.format(nearestDebt.dueDate);
      if (diffDays < 0) {
        warningMessage =
            'Có khoản nợ quá hạn ${diffDays.abs()} ngày (hạn $dueDateStr). Vui lòng thanh toán để mở khóa.';
      } else if (diffDays == 0) {
        warningMessage = 'Hạn thanh toán hôm nay ($dueDateStr) · cần trả ${currencyFormatter.format(dueDebt)}đ';
      } else {
        warningMessage = 'Hạn gần nhất $dueDateStr · còn $diffDays ngày';
      }
    }

    final bool canUseBnplTransfer = profile.isActive && profile.availableLimit > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Card
        MockupHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Hạn mức khả dụng',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                  MockupStatusPill(
                    text: profile.isRestricted ? 'Tạm khóa quá hạn' : 'Đang hoạt động',
                    type: profile.isRestricted ? MockupPillType.er : MockupPillType.ok,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${currencyFormatter.format(profile.availableLimit)} đ',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onAccent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tổng hạn mức: ${currencyFormatter.format(profile.creditLimit)} đ',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.onAccent),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Quick Actions: Chuyển tiền bằng BNPL & Xem danh sách khoản nợ
        Row(
          children: [
            Expanded(
              child: MockupPrimaryButton(
                label: 'Chuyển bằng BNPL',
                icon: Icons.send_rounded,
                onPressed: canUseBnplTransfer
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TransferScreen(initialFundingSource: 'BNPL'),
                          ),
                        );
                      }
                    : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MockupSecondaryButton(
                label: 'Khoản nợ (${openDebts.length})',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BnplDebtsScreen()),
                  );
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Summary Card
        MockupCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            children: [
              mockupKeyValue(
                'Tổng dư nợ hiện tại',
                '${currencyFormatter.format(totalDebt)} đ',
                isEmphasized: true,
              ),
              const SizedBox(height: 6),
              mockupKeyValue(
                'Cần trả kỳ gần nhất',
                '${currencyFormatter.format(dueDebt)} đ',
              ),
              const SizedBox(height: 6),
              mockupKeyValue(
                'Ngày chốt / Hạn trả',
                'Ngày ${profile.billingDay} / Ngày ${profile.dueDay}',
              ),
            ],
          ),
        ),

        if (warningMessage != null) ...[
          const SizedBox(height: 10),
          mockupWarningBanner(warningMessage),
        ],

        const SizedBox(height: 14),

        const MockupSectionTitle(title: 'Chọn cách trả nợ'),
        const SizedBox(height: 4),

        if (totalDebt <= 0)
          const MockupCard(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Center(
              child: Text(
                'Bạn không có dư nợ cần thanh toán.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ),
          )
        else ...[
          _buildRepayOptionCard(
            title: 'Trả khoản đến hạn',
            subtitle: 'Thanh toán kỳ gần nhất / quá hạn',
            amountText: '${currencyFormatter.format(dueDebt)} đ',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BnplRepaymentScreen(initialMethod: 'DUE'),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          _buildRepayOptionCard(
            title: 'Tất toán toàn bộ',
            subtitle: 'Trả hết dư nợ và khôi phục 100% hạn mức',
            amountText: '${currencyFormatter.format(totalDebt)} đ',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BnplRepaymentScreen(initialMethod: 'FULL'),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Opacity(
            opacity: hasOverdue ? 0.5 : 1.0,
            child: _buildRepayOptionCard(
              title: 'Trả một phần',
              subtitle: hasOverdue
                  ? 'Tạm khóa khi có khoản nợ quá hạn'
                  : 'Nhập số tiền mong muốn (tối thiểu 50.000đ)',
              amountText: hasOverdue ? 'Đã khóa' : 'Tự nhập',
              onTap: hasOverdue
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BnplRepaymentScreen(initialMethod: 'PARTIAL'),
                        ),
                      );
                    },
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildRepayOptionCard({
    required String title,
    required String subtitle,
    required String amountText,
    VoidCallback? onTap,
  }) {
    return MockupCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amountText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textAccent,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, size: 16, color: AppTheme.textMuted),
        ],
      ),
    );
  }
}
