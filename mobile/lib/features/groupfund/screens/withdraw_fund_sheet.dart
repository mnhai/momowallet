import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/group_fund_model.dart';
import '../providers/group_fund_provider.dart';

class WithdrawFundSheet extends ConsumerStatefulWidget {
  final GroupFundModel fund;

  const WithdrawFundSheet({super.key, required this.fund});

  @override
  ConsumerState<WithdrawFundSheet> createState() => _WithdrawFundSheetState();
}

class _WithdrawFundSheetState extends ConsumerState<WithdrawFundSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _withdrawAll() {
    _amountController.text = widget.fund.balance.toString();
  }

  Future<void> _submit() async {
    final amountText = _amountController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền rút hợp lệ')),
      );
      return;
    }

    if (amount > widget.fund.balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Số tiền rút vượt quá số dư quỹ (${_currencyFormat.format(widget.fund.balance)})',
          ),
        ),
      );
      return;
    }

    if (widget.fund.maxWithdrawPerTxn != null && amount > widget.fund.maxWithdrawPerTxn!) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Vượt quá hạn mức rút mỗi lần (${_currencyFormat.format(widget.fund.maxWithdrawPerTxn)})',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(groupFundActionNotifierProvider.notifier).withdraw(
            widget.fund.id,
            amount,
            note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          );

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rút ${_currencyFormat.format(amount)} về Ví chính thành công (BR-22)!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi rút tiền: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWithdraw = widget.fund.maxWithdrawPerTxn;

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
                'Rút tiền về Ví chính',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Quy tắc BR-22: Tiền rút từ quỹ nhóm bắt buộc được hoàn chuyển về Ví chính của Trưởng nhóm.',
                    style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Số dư quỹ khả dụng: ${_currencyFormat.format(widget.fund.balance)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextButton(
                onPressed: widget.fund.balance > 0 ? _withdrawAll : null,
                child: const Text('Rút tất cả'),
              ),
            ],
          ),
          if (maxWithdraw != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Hạn mức rút mỗi lần tối đa: ${_currencyFormat.format(maxWithdraw)}',
                style: TextStyle(fontSize: 12, color: Colors.grey[700]),
              ),
            ),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              labelText: 'Số tiền rút (VND)',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Lý do rút tiền (tùy chọn)',
              prefixIcon: Icon(Icons.notes),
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
                backgroundColor: Colors.orange[800],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Xác nhận rút về Ví chính', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
