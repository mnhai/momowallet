import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/recipient.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../repositories/transaction_repository.dart';
import '../../widgets/pin_verification_dialog.dart';
import 'transaction_detail_screen.dart';

class TransferScreen extends ConsumerStatefulWidget {
  const TransferScreen({super.key});

  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  Timer? _debounceTimer;
  bool _isLookingUp = false;
  RecipientModel? _recipient;
  String? _lookupError;
  bool _isSubmitting = false;

  final List<int> _quickAmounts = [50000, 100000, 200000, 500000, 1000000, 2000000];

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _phoneController.removeListener(_onPhoneChanged);
    _phoneController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onPhoneChanged() {
    _debounceTimer?.cancel();
    final text = _phoneController.text.trim();
    if (text.length >= 10) {
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _performLookup(text);
      });
    } else {
      setState(() {
        _recipient = null;
        _lookupError = null;
      });
    }
  }

  Future<void> _performLookup(String phone) async {
    setState(() {
      _isLookingUp = true;
      _lookupError = null;
      _recipient = null;
    });

    try {
      final repo = ref.read(transactionRepositoryProvider);
      final res = await repo.lookupRecipient(phone);
      if (mounted) {
        setState(() {
          _recipient = res;
          _isLookingUp = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLookingUp = false;
          _lookupError = e.toString().replaceAll('Exception:', '').trim();
        });
      }
    }
  }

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

  void _onQuickAmountSelected(int amount) {
    _amountController.text = amount.toString();
    setState(() {});
  }

  int get _parsedAmount {
    return int.tryParse(_amountController.text.trim().replaceAll('.', '').replaceAll(',', '')) ?? 0;
  }

  Future<void> _handleTransfer() async {
    if (_recipient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn người nhận hợp lệ')),
      );
      return;
    }

    final amount = _parsedAmount;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền hợp lệ')),
      );
      return;
    }

    final wallet = ref.read(walletProvider).wallet;
    final available = wallet?.availableBalance ?? 0;
    if (amount > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Số dư khả dụng không đủ để chuyển tiền'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final user = ref.read(userProvider).user;
    final userId = user?.id ?? '';

    setState(() => _isSubmitting = true);

    try {
      final challengeRepo = ref.read(challengeRepositoryProvider);
      // 1. Tạo challenge SYS-01
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'TRANSFER',
        subjectId: userId,
        purpose: 'TRANSFER',
        allowedMethods: 'PIN',
      );

      setState(() => _isSubmitting = false);
      if (!mounted) return;

      // 2. Mở dialog PIN
      TransactionModel? completedTxn;
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực chuyển tiền',
        subtitle: 'Nhập mã PIN để chuyển ${_formatCurrency(amount)} tới ${_recipient!.fullName}',
        onConfirm: (pin) async {
          // Verify PIN
          final challengeRes = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
          );

          final authToken = challengeRes.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          // 3. Thực hiện chuyển tiền
          completedTxn = await ref.read(transactionsProvider.notifier).executeTransfer(
            recipientPhone: _phoneController.text.trim(),
            amount: amount,
            note: _noteController.text.trim(),
            authToken: authToken,
          );
        },
      );

      if (pinResult == true && completedTxn != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => TransactionDetailScreen(transaction: completedTxn!),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception:', '').trim()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final availableBalance = walletState.wallet?.availableBalance ?? 0;
    final amount = _parsedAmount;
    final canSubmit = _recipient != null && amount > 0 && !_isSubmitting;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyển tiền ví'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Available balance info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Số dư khả dụng:', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                  Text(
                    _formatCurrency(availableBalance),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Recipient Phone Input
            const Text('Số điện thoại người nhận', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: 'Nhập số điện thoại ví nhận',
                prefixIcon: const Icon(Icons.phone_iphone_rounded, color: AppTheme.primaryColor),
                suffixIcon: _isLookingUp
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 10),

            // Lookup result card
            if (_recipient != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.green,
                      radius: 20,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _recipient!.fullName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _recipient!.phoneMasked,
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.check_circle, color: Colors.green),
                  ],
                ),
              ),
            if (_lookupError != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.errorColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lookupError!,
                        style: const TextStyle(color: AppTheme.errorColor, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Amount Input
            const Text('Số tiền chuyển', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '0',
                suffixText: 'đ',
                prefixIcon: Icon(Icons.monetization_on_rounded, color: AppTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 12),

            // Quick amount chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickAmounts.map((amt) {
                final isSelected = _parsedAmount == amt;
                return ChoiceChip(
                  label: Text(_formatCurrency(amt)),
                  selected: isSelected,
                  onSelected: (_) => _onQuickAmountSelected(amt),
                  selectedColor: AppTheme.primaryColor.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: isSelected ? AppTheme.primaryColor : const Color(0xFF334155),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Note Input
            const Text('Lời nhắn (không bắt buộc)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Nhập nội dung chuyển tiền',
                prefixIcon: Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 16),

            // Fee and Total summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Phí chuyển tiền:', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                      const Text('Miễn phí (0 đ)', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tổng tiền trừ ví:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(
                        _formatCurrency(amount),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primaryColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              onPressed: canSubmit ? _handleTransfer : null,
              child: _isSubmitting
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Chuyển tiền ngay'),
            ),
          ],
        ),
      ),
    );
  }
}
