import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../models/term_deposit.dart';
import '../../providers/savings_provider.dart';
import '../../repositories/savings_repository.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';

class TermDepositDetailScreen extends ConsumerStatefulWidget {
  final String depositId;

  const TermDepositDetailScreen({super.key, required this.depositId});

  @override
  ConsumerState<TermDepositDetailScreen> createState() => _TermDepositDetailScreenState();
}

class _TermDepositDetailScreenState extends ConsumerState<TermDepositDetailScreen> {
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  TermDepositModel? _deposit;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(savingsRepositoryProvider);
      final detail = await repo.getDepositDetail(widget.depositId);
      if (mounted) {
        setState(() {
          _deposit = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _handleSettle() async {
    if (_deposit == null) return;

    try {
      final notifier = ref.read(savingsNotifierProvider.notifier);
      final preview = await notifier.previewSettle(_deposit!.id);

      if (!mounted) return;

      if (preview.isEarly) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
                const SizedBox(width: 8),
                const Text('Cảnh báo rút sớm'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sổ tiết kiệm chưa đến ngày đáo hạn (${_deposit!.maturityDate}).',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Lãi suất sẽ bị hạ từ ${(preview.appliedRate * 100).toStringAsFixed(2)}% xuống 0.1%/năm.\n'
                  '• Tiền gốc: ${_currencyFormat.format(preview.settleAmount)}\n'
                  '• Tiền lãi nhận: ${_currencyFormat.format(preview.interest)}\n'
                  '• Tổng nhận về ví: ${_currencyFormat.format(preview.payout)}',
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bạn có chắc chắn muốn tất toán ngay hôm nay?',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Giữ lại'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Tất toán ngay'),
              ),
            ],
          ),
        );

        if (proceed != true) return;
      }

      // Require PIN confirmation
      if (!mounted) return;
      final confirmed = await PinVerificationDialog.show(
        context,
        title: 'Xác thực tất toán sổ',
        subtitle: 'Xác nhận tất toán ${_currencyFormat.format(preview.payout)} về ví chính',
        onConfirm: (pin) async {
          await ref.read(savingsNotifierProvider.notifier).settleDeposit(_deposit!.id);
        },
      );

      if (confirmed == true && mounted) {
        AppFeedback.showSuccess(context, 'Tất toán sổ tiết kiệm thành công!');
        _fetchDetail();
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Lỗi: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.surface2,
        appBar: MockupHeader(
          title: 'Chi tiết sổ tiết kiệm',
          onBack: () => Navigator.of(context).pop(),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _deposit == null) {
      return Scaffold(
        backgroundColor: AppTheme.surface2,
        appBar: MockupHeader(
          title: 'Chi tiết sổ tiết kiệm',
          onBack: () => Navigator.of(context).pop(),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage ?? 'Không tìm thấy sổ'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetchDetail, child: const Text('Thử lại')),
            ],
          ),
        ),
      );
    }

    final d = _deposit!;
    Color statusColor = d.isClosed
        ? AppTheme.textMuted
        : (d.displayStatus == 'Đến hạn' ? AppTheme.textSuccess : AppTheme.fillAccent);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Chi tiết sổ tiết kiệm',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kỳ hạn ${d.termDays} ngày', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        d.displayStatus,
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _currencyFormat.format(d.principalRemaining),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tiền gửi ban đầu: ${_currencyFormat.format(d.principalInitial)}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const Divider(height: 24),
                _buildInfoRow('Lãi suất cam kết', '${(d.annualRate * 100).toStringAsFixed(2)}%/năm', isHighlight: true),
                _buildInfoRow('Lãi rút trước hạn', '${(d.earlyWithdrawRate * 100).toStringAsFixed(2)}%/năm'),
                _buildInfoRow('Ngày gửi', d.openedAt.substring(0, 10)),
                _buildInfoRow('Ngày đáo hạn', d.maturityDate),
                _buildInfoRow('Lãi dự kiến khi đáo hạn', _currencyFormat.format(d.expectedInterest), isHighlight: true),
                _buildInfoRow('Lãi tạm tính đến hôm nay', _currencyFormat.format(d.interimInterestToday)),
                if (d.isClosed) ...[
                  _buildInfoRow('Tổng lãi đã trả', _currencyFormat.format(d.interestPaidTotal)),
                  if (d.closedAt != null) _buildInfoRow('Ngày tất toán', d.closedAt!.substring(0, 10)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Settle button
          if (d.isActive)
            ElevatedButton.icon(
              onPressed: _handleSettle,
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: const Text('Tất toán sổ tiết kiệm'),
              style: ElevatedButton.styleFrom(
                backgroundColor: d.displayStatus == 'Đến hạn' ? AppTheme.successColor : AppTheme.primaryColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
              color: isHighlight ? AppTheme.successColor : Colors.black87,
              fontSize: isHighlight ? 14 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
