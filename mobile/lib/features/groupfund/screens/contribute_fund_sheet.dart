import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_formatter.dart';
import '../models/group_fund_model.dart';
import '../providers/group_fund_provider.dart';

class ContributeFundSheet extends ConsumerStatefulWidget {
  final GroupFundModel fund;

  const ContributeFundSheet({super.key, required this.fund});

  @override
  ConsumerState<ContributeFundSheet> createState() => _ContributeFundSheetState();
}

class _ContributeFundSheetState extends ConsumerState<ContributeFundSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  bool _isLoading = false;

  final List<int> _quickAmounts = [50000, 100000, 200000, 500000, 1000000];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _selectQuickAmount(int amount) {
    _amountController.text = amount.toString();
  }

  Future<void> _submit() async {
    final amountText = _amountController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(amountText);

    if (amount == null || amount <= 0) {
      AppFeedback.showError(context, 'Vui lòng nhập số tiền hợp lệ');
      return;
    }

    if (widget.fund.minContribution != null && amount < widget.fund.minContribution!) {
      AppFeedback.showError(
        context,
        'Mức đóng góp tối thiểu là ${AppFormatter.vnd(widget.fund.minContribution!)}',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(groupFundActionNotifierProvider.notifier).contribute(
            widget.fund.id,
            amount,
            note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          );

      if (mounted) {
        Navigator.pop(context, true);
        AppFeedback.showSuccess(
          context,
          'Đóng góp thành công ${AppFormatter.vnd(amount)} vào quỹ!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Lỗi đóng góp: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final minContrib = widget.fund.minContribution;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nạp tiền vào quỹ',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Text(
            widget.fund.name,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 16),
          if (minContrib != null)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppTheme.bgAccent.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    'Mức đóng tối thiểu: ${_currencyFormat.format(minContrib)}',
                    style: const TextStyle(fontSize: 13, color: Colors.blue),
                  ),
                ],
              ),
            ),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              labelText: 'Số tiền muốn nạp (VND)',
              prefixIcon: Icon(Icons.monetization_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: _quickAmounts.map((amt) {
              return ActionChip(
                label: Text(_currencyFormat.format(amt)),
                onPressed: () => _selectQuickAmount(amt),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Lời nhắn (tùy chọn)',
              prefixIcon: Icon(Icons.message_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Xác nhận nạp tiền', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
