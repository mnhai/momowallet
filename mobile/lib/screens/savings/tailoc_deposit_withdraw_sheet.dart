import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/savings_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/pin_verification_dialog.dart';

class TailocDepositWithdrawSheet extends ConsumerStatefulWidget {
  final bool isDeposit;

  const TailocDepositWithdrawSheet({super.key, required this.isDeposit});

  @override
  ConsumerState<TailocDepositWithdrawSheet> createState() => _TailocDepositWithdrawSheetState();
}

class _TailocDepositWithdrawSheetState extends ConsumerState<TailocDepositWithdrawSheet> {
  final _amountController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  String? _errorMessage;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _quickAdd(int addAmount) {
    final current = int.tryParse(_amountController.text.replaceAll('.', '')) ?? 0;
    _amountController.text = (current + addAmount).toString();
  }

  void _setMax(int maxAmount) {
    _amountController.text = maxAmount.toString();
  }

  Future<void> _submit() async {
    final clean = _amountController.text.replaceAll('.', '').replaceAll(',', '').trim();
    final amount = int.tryParse(clean) ?? 0;

    if (amount <= 0) {
      setState(() {
        _errorMessage = 'Vui lòng nhập số tiền hợp lệ';
      });
      return;
    }

    if (widget.isDeposit && amount < 100000) {
      setState(() {
        _errorMessage = 'Số tiền nạp tối thiểu là 100.000đ';
      });
      return;
    }

    final title = widget.isDeposit ? 'Xác thực nạp Ví Tài Lộc' : 'Xác thực rút tiền về ví chính';
    final subtitle = 'Số tiền: ${_currencyFormat.format(amount)}';

    final confirmed = await PinVerificationDialog.show(
      context,
      title: title,
      subtitle: subtitle,
      onConfirm: (pin) async {
        final notifier = ref.read(savingsNotifierProvider.notifier);
        if (widget.isDeposit) {
          await notifier.depositTailoc(amount: amount);
        } else {
          await notifier.withdrawTailoc(amount: amount);
        }
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isDeposit ? 'Nạp tiền vào Ví Tài Lộc thành công!' : 'Rút tiền về ví chính thành công!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final tailocAsync = ref.watch(tailocOverviewProvider);

    final walletBal = walletState.wallet?.availableBalance ?? 0;
    final tailocBal = tailocAsync.value?.balance ?? 0;

    final available = widget.isDeposit ? walletBal : tailocBal;
    final sourceLabel = widget.isDeposit ? 'Số dư ví chính khả dụng:' : 'Số dư Ví Tài Lộc khả dụng:';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.isDeposit ? 'Nạp tiền vào Ví Tài Lộc' : 'Rút tiền từ Ví Tài Lộc',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Available banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(sourceLabel, style: TextStyle(color: Colors.grey.shade700)),
                  Text(
                    _currencyFormat.format(available),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Input amount
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              autofocus: true,
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() => _errorMessage = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Số tiền',
                hintText: widget.isDeposit ? 'Tối thiểu 100.000đ' : 'Nhập số tiền cần rút',
                suffixText: 'VND',
                errorText: _errorMessage,
              ),
            ),
            const SizedBox(height: 10),

            // Quick chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(label: const Text('+100.000đ'), onPressed: () => _quickAdd(100000)),
                  const SizedBox(width: 6),
                  ActionChip(label: const Text('+500.000đ'), onPressed: () => _quickAdd(500000)),
                  const SizedBox(width: 6),
                  ActionChip(label: const Text('+1.000.000đ'), onPressed: () => _quickAdd(1000000)),
                  const SizedBox(width: 6),
                  ActionChip(label: const Text('+2.000.000đ'), onPressed: () => _quickAdd(2000000)),
                  const SizedBox(width: 6),
                  ActionChip(label: const Text('Tối đa'), onPressed: () => _setMax(available)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Policy note
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.isDeposit
                        ? 'Tiền nạp vào Ví Tài Lộc sinh lãi 1%/năm, tính theo số dư cuối ngày.'
                        : 'Rút tiền không kỳ hạn, không bị phạt và được chuyển ngay về ví chính.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Confirm button
            ElevatedButton(
              onPressed: _submit,
              child: Text(widget.isDeposit ? 'Xác nhận nạp tiền' : 'Xác nhận rút tiền'),
            ),
          ],
        ),
      ),
    );
  }
}
