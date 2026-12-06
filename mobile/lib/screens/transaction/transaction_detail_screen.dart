import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/expense/models/expense_category.dart';
import '../../features/expense/providers/expense_provider.dart';
import '../../features/expense/repositories/expense_repository.dart';
import '../../features/expense/screens/category_picker_sheet.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/mockup_widgets.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  ConsumerState<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends ConsumerState<TransactionDetailScreen> {
  ExpenseCategoryModel? _assignedCategory;
  bool _isUpdatingCategory = false;

  @override
  void initState() {
    super.initState();
    _assignedCategory = widget.transaction.category;
  }

  String _formatCurrency(int amount) {
    final absStr = amount.abs().toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = absStr.length - 1; i >= 0; i--) {
      buffer.write(absStr[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    final formatted = buffer.toString().split('').reversed.join('');
    return '${amount < 0 ? '-' : ''}$formatted đ';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '--';
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    final s = local.second.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min:$s';
  }

  MockupPillType _getPillType(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return MockupPillType.ok;
      case 'PENDING':
        return MockupPillType.wn;
      case 'FAILED':
        return MockupPillType.er;
      default:
        return MockupPillType.accent;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return AppTheme.textSuccess;
      case 'PENDING':
        return AppTheme.textWarning;
      case 'FAILED':
        return AppTheme.textDanger;
      default:
        return AppTheme.textSecondary;
    }
  }

  Color _getStatusBg(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return AppTheme.bgSuccess;
      case 'PENDING':
        return AppTheme.bgWarning;
      case 'FAILED':
        return AppTheme.bgDanger;
      default:
        return AppTheme.surface1;
    }
  }

  String _getStatusText(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return 'Thành công';
      case 'PENDING':
        return 'Đang xử lý';
      case 'FAILED':
        return 'Thất bại';
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return Icons.check_circle_rounded;
      case 'PENDING':
        return Icons.access_time_filled_rounded;
      case 'FAILED':
        return Icons.cancel_rounded;
      default:
        return Icons.info_rounded;
    }
  }

  String _getTypeTitle(String type) {
    switch (type.toUpperCase()) {
      case 'TRANSFER':
        return 'Chuyển tiền ví';
      case 'TOPUP':
        return 'Nạp tiền vào ví';
      case 'WITHDRAW':
        return 'Rút tiền về ngân hàng';
      default:
        return 'Giao dịch ví';
    }
  }

  Future<void> _chooseCategory() async {
    final selected = await CategoryPickerSheet.show(
      context,
      initialCategoryId: _assignedCategory?.id,
    );

    if (selected != null && mounted) {
      setState(() => _isUpdatingCategory = true);
      try {
        final repo = ref.read(expenseRepositoryProvider);
        final result = await repo.assignCategory(widget.transaction.id, selected.id);
        ref.read(transactionsProvider.notifier).fetchTransactions();
        ref.invalidate(expenseStatsProvider);
        if (mounted) {
          setState(() => _assignedCategory = result);
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(content: Text('Đã gán danh mục: ${result.nameVi}')),
            );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _assignedCategory = selected);
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text('Đã cập nhật tạm danh mục: ${selected.nameVi}'),
              ),
            );
        }
      } finally {
        if (mounted) {
          setState(() => _isUpdatingCategory = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final txn = widget.transaction;
    final statusColor = _getStatusColor(txn.status);
    final statusBg = _getStatusBg(txn.status);
    final statusText = _getStatusText(txn.status);
    final isPositive = txn.isIncome;
    final signedAmount = '${isPositive ? '+' : '-'}${_formatCurrency(txn.amount)}';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Chi tiết giao dịch',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Summary / Status Header Card
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: statusBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _getStatusIcon(txn.status),
                        size: 24,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MockupStatusPill(
                      text: statusText,
                      type: _getPillType(txn.status),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getTypeTitle(txn.type),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      signedAmount,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: isPositive ? AppTheme.textSuccess : AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(txn.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Transaction Info Card
              const MockupSectionTitle(title: 'Thông tin chi tiết'),
              MockupCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildDetailRow(
                      label: 'Mã giao dịch',
                      valueWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              txn.code.isNotEmpty ? txn.code : txn.id,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () {
                              final copyVal = txn.code.isNotEmpty ? txn.code : txn.id;
                              Clipboard.setData(ClipboardData(text: copyVal));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Đã sao chép mã giao dịch')),
                              );
                            },
                            child: const Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: AppTheme.textAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 18, color: AppTheme.border),
                    mockupKeyValue('Loại giao dịch', _getTypeTitle(txn.type)),
                    const SizedBox(height: 8),
                    mockupKeyValue('Thời gian tạo', _formatDateTime(txn.createdAt)),
                    if (txn.completedAt != null) ...[
                      const SizedBox(height: 8),
                      mockupKeyValue('Hoàn tất lúc', _formatDateTime(txn.completedAt)),
                    ],

                    if (txn.counterpartyInfo != null) ...[
                      const Divider(height: 18, color: AppTheme.border),
                      if (txn.counterpartyInfo!.name != null &&
                          txn.counterpartyInfo!.name!.isNotEmpty) ...[
                        _buildTextDetailRow(
                          label: txn.type.toUpperCase() == 'TOPUP'
                              ? 'Nguồn tiền'
                              : 'Người nhận / Đích',
                          value: txn.counterpartyInfo!.name!,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (txn.counterpartyInfo!.phoneMasked != null &&
                          txn.counterpartyInfo!.phoneMasked!.isNotEmpty) ...[
                        mockupKeyValue('Số điện thoại', txn.counterpartyInfo!.phoneMasked!),
                        const SizedBox(height: 8),
                      ],
                      if (txn.counterpartyInfo!.bankName != null &&
                          txn.counterpartyInfo!.bankName!.isNotEmpty) ...[
                        mockupKeyValue('Ngân hàng', txn.counterpartyInfo!.bankName!),
                        const SizedBox(height: 8),
                      ],
                      if (txn.counterpartyInfo!.accountNumberMasked != null &&
                          txn.counterpartyInfo!.accountNumberMasked!.isNotEmpty)
                        mockupKeyValue(
                          'Số tài khoản',
                          txn.counterpartyInfo!.accountNumberMasked!,
                        ),
                    ],

                    const Divider(height: 18, color: AppTheme.border),
                    mockupKeyValue('Số tiền giao dịch', _formatCurrency(txn.amount)),
                    const SizedBox(height: 8),
                    mockupKeyValue(
                      'Phí giao dịch',
                      txn.fee > 0 ? _formatCurrency(txn.fee) : 'Miễn phí (0 đ)',
                    ),
                    const SizedBox(height: 8),
                    mockupKeyValue(
                      'Tổng thanh toán',
                      _formatCurrency(txn.totalAmount > 0 ? txn.totalAmount : txn.amount),
                      isEmphasized: true,
                    ),

                    if (txn.type.toUpperCase() != 'TOPUP' &&
                        txn.type.toUpperCase() != 'WITHDRAW' &&
                        !txn.isIncome) ...[
                      const Divider(height: 18, color: AppTheme.border),
                      _buildDetailRow(
                        label: 'Danh mục chi tiêu',
                        valueWidget: InkWell(
                          onTap: _isUpdatingCategory ? null : _chooseCategory,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.bgAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isUpdatingCategory)
                                  const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                else
                                  const Icon(
                                    Icons.category_outlined,
                                    size: 13,
                                    color: AppTheme.textAccent,
                                  ),
                                const SizedBox(width: 5),
                                Text(
                                  _assignedCategory?.nameVi ?? 'Phân loại',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textAccent,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(Icons.edit, size: 11, color: AppTheme.textAccent),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (txn.note != null && txn.note!.trim().isNotEmpty) ...[
                      const Divider(height: 18, color: AppTheme.border),
                      _buildTextDetailRow(label: 'Nội dung', value: txn.note!),
                    ],
                  ],
                ),
              ),

              if (txn.failureReason != null && txn.failureReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                MockupCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, size: 16, color: AppTheme.textDanger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lý do thất bại',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDanger,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              txn.failureReason!,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              MockupPrimaryButton(
                label: 'Hoàn tất',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required Widget valueWidget,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(child: valueWidget),
      ],
    );
  }

  Widget _buildTextDetailRow({
    required String label,
    required String value,
  }) {
    return _buildDetailRow(
      label: label,
      valueWidget: Text(
        value,
        textAlign: TextAlign.end,
        style: const TextStyle(
          fontSize: 12,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}
