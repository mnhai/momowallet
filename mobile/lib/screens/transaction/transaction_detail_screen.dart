import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/expense/models/expense_category.dart';
import '../../features/expense/repositories/expense_repository.dart';
import '../../features/expense/screens/category_picker_sheet.dart';
import '../../models/transaction.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  ConsumerState<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends ConsumerState<TransactionDetailScreen> {
  ExpenseCategoryModel? _assignedCategory;
  bool _isUpdatingCategory = false;

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return '${buffer.toString().split('').reversed.join('')} đ';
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

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
        return AppTheme.successColor;
      case 'PENDING':
        return Colors.orange;
      case 'FAILED':
        return AppTheme.errorColor;
      default:
        return Colors.grey;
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
      setState(() {
        _isUpdatingCategory = true;
      });
      try {
        final repo = ref.read(expenseRepositoryProvider);
        final result = await repo.assignCategory(widget.transaction.id, selected.id);
        if (mounted) {
          setState(() {
            _assignedCategory = result;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã gán danh mục: ${result.nameVi}')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi phân loại giao dịch: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUpdatingCategory = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final txn = widget.transaction;
    final statusColor = _getStatusColor(txn.status);
    final statusText = _getStatusText(txn.status);
    final statusIcon = _getStatusIcon(txn.status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Status and Amount Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(statusIcon, color: statusColor, size: 56),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _formatCurrency(txn.amount),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getTypeTitle(txn.type),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    context,
                    label: 'Mã giao dịch',
                    valueWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          txn.code,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: txn.code));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Đã sao chép mã giao dịch')),
                            );
                          },
                          child: const Icon(Icons.copy_rounded, size: 16, color: AppTheme.primaryColor),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 20),
                  _buildDetailRow(
                    context,
                    label: 'Thời gian tạo',
                    value: _formatDateTime(txn.createdAt),
                  ),
                  if (txn.completedAt != null) ...[
                    const Divider(height: 20),
                    _buildDetailRow(
                      context,
                      label: 'Thời gian hoàn tất',
                      value: _formatDateTime(txn.completedAt),
                    ),
                  ],
                  const Divider(height: 20),
                  _buildDetailRow(
                    context,
                    label: 'Phí giao dịch',
                    value: txn.fee == 0 ? 'Miễn phí (0 đ)' : _formatCurrency(txn.fee),
                  ),
                  const Divider(height: 20),
                  _buildDetailRow(
                    context,
                    label: 'Tổng số tiền',
                    value: _formatCurrency(txn.totalAmount),
                    isBold: true,
                  ),

                  // Expense Category (EXP-02)
                  if (txn.status.toUpperCase() == 'SUCCESS') ...[
                    const Divider(height: 20),
                    _buildDetailRow(
                      context,
                      label: 'Danh mục chi tiêu',
                      valueWidget: _isUpdatingCategory
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : InkWell(
                              onTap: _chooseCategory,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _assignedCategory?.nameVi ?? 'Chưa phân loại',
                                    style: TextStyle(
                                      color: _assignedCategory != null ? AppTheme.primaryColor : Colors.grey.shade600,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.edit, size: 14, color: AppTheme.primaryColor),
                                ],
                              ),
                            ),
                    ),
                  ],

                  // Counterparty info
                  if (txn.counterpartyInfo != null) ...[
                    const Divider(height: 20),
                    if (txn.counterpartyInfo!.name != null)
                      _buildDetailRow(
                        context,
                        label: txn.type == 'TRANSFER' ? 'Người nhận / gửi' : 'Chủ tài khoản',
                        value: txn.counterpartyInfo!.name!,
                        isBold: true,
                      ),
                    if (txn.counterpartyInfo!.phoneMasked != null) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        label: 'Số điện thoại',
                        value: txn.counterpartyInfo!.phoneMasked!,
                      ),
                    ],
                    if (txn.counterpartyInfo!.bankName != null) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        label: 'Ngân hàng',
                        value: txn.counterpartyInfo!.bankName!,
                      ),
                    ],
                    if (txn.counterpartyInfo!.accountNumberMasked != null) ...[
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        label: 'Số tài khoản',
                        value: txn.counterpartyInfo!.accountNumberMasked!,
                      ),
                    ],
                  ],

                  // Note
                  if (txn.note != null && txn.note!.isNotEmpty) ...[
                    const Divider(height: 20),
                    _buildDetailRow(
                      context,
                      label: 'Lời nhắn',
                      value: txn.note!,
                    ),
                  ],

                  // Failure Reason
                  if (txn.failureReason != null && txn.failureReason!.isNotEmpty) ...[
                    const Divider(height: 20),
                    _buildDetailRow(
                      context,
                      label: 'Lý do lỗi',
                      value: txn.failureReason!,
                      valueColor: AppTheme.errorColor,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Back button
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Hoàn tất'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    String? value,
    Widget? valueWidget,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: valueWidget ??
              Text(
                value ?? '--',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                  color: valueColor ?? const Color(0xFF1E293B),
                ),
              ),
        ),
      ],
    );
  }
}
