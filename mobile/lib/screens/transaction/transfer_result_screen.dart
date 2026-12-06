import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/transaction.dart';
import '../../widgets/mockup_widgets.dart';
import 'transaction_detail_screen.dart';

class TransferResultScreen extends StatelessWidget {
  final TransactionModel? transaction;
  final String recipientName;
  final String? recipientChannel;
  final String? recipientAccount;
  final int amount;
  final String note;
  final String transactionCode;

  const TransferResultScreen({
    super.key,
    this.transaction,
    this.recipientName = 'Nguyễn V* A',
    this.recipientChannel,
    this.recipientAccount,
    this.amount = 1000000,
    this.note = 'Tiền ăn trưa',
    this.transactionCode = 'TX261110K7Q2M9XA',
  });

  String _formatCurrency(int val) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(val)}đ';
  }

  TransactionModel _buildEffectiveTransaction() {
    if (transaction != null) return transaction!;
    return TransactionModel(
      id: transactionCode,
      code: transactionCode,
      type: 'TRANSFER',
      status: 'SUCCESS',
      amount: amount,
      fee: 0,
      totalAmount: amount,
      createdAt: DateTime.now(),
      completedAt: DateTime.now(),
      note: note,
      counterpartyInfo: CounterpartyInfoModel(
        name: recipientName,
        bankName: recipientChannel,
        accountNumberMasked: recipientAccount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTxn = _buildEffectiveTransaction();
    final timeStr = effectiveTxn.createdAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(effectiveTxn.createdAt!.toLocal())
        : DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    final isPending = effectiveTxn.status.toUpperCase() == 'PENDING';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),

              // Status Icon (.ic)
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isPending ? AppTheme.bgWarning : AppTheme.bgSuccess,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPending ? Icons.access_time_rounded : Icons.check,
                    size: 26,
                    color: isPending ? AppTheme.textWarning : AppTheme.textSuccess,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Title
              Center(
                child: Text(
                  isPending ? 'Giao dịch đang xử lý' : 'Chuyển tiền thành công',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // Amount
              Center(
                child: Text(
                  _formatCurrency(effectiveTxn.amount),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Details Card (.cd)
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    _wrappedKeyValue('Người nhận', recipientName),
                    if (recipientChannel != null) ...[
                      const SizedBox(height: 8),
                      _wrappedKeyValue('Kênh / Ngân hàng', recipientChannel!),
                    ],
                    if (recipientAccount != null) ...[
                      const SizedBox(height: 8),
                      _wrappedKeyValue('Số TK / SĐT', recipientAccount!),
                    ],
                    const SizedBox(height: 8),
                    mockupKeyValue('Thời gian', timeStr),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _wrappedKeyValue('Nội dung', note),
                    ],
                    const SizedBox(height: 8),
                    mockupKeyValue('Mã GD', effectiveTxn.code),
                  ],
                ),
              ),

              const Spacer(),

              // Secondary button: Xem chi tiết -> mở TransactionDetailScreen
              MockupSecondaryButton(
                label: 'Xem chi tiết',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TransactionDetailScreen(transaction: effectiveTxn),
                    ),
                  );
                },
              ),

              const SizedBox(height: 8),

              // Primary button: Về trang chủ
              MockupPrimaryButton(
                label: 'Về trang chủ',
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),

              const SizedBox(height: 12),

              // Note text (.mu)
              const Center(
                child: Text(
                  'Nếu Đang xử lý: app tự kiểm tra lại, không gửi lại yêu cầu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wrappedKeyValue(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
          ),
        ),
      ],
    );
  }
}
