import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bank_link.dart';
import '../../models/transaction.dart';
import '../../providers/bank_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/pin_verification_dialog.dart';
import '../bank/link_bank_screen.dart';
import 'transaction_detail_screen.dart';

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _amountController = TextEditingController();
  BankLinkModel? _selectedBankLink;
  bool _isSubmitting = false;

  final List<int> _quickAmounts = [100000, 200000, 500000, 1000000, 2000000];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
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

  int get _parsedAmount {
    return int.tryParse(_amountController.text.trim().replaceAll('.', '').replaceAll(',', '')) ?? 0;
  }

  void _onQuickAmountSelected(int amount) {
    _amountController.text = amount.toString();
    setState(() {});
  }

  Future<void> _handleWithdraw() async {
    if (_selectedBankLink == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ngân hàng nhận tiền')),
      );
      return;
    }

    final amount = _parsedAmount;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền rút hợp lệ')),
      );
      return;
    }

    final wallet = ref.read(walletProvider).wallet;
    final available = wallet?.availableBalance ?? 0;
    if (amount > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Số tiền rút vượt quá số dư khả dụng hiện có'),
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
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'WITHDRAW',
        subjectId: userId,
        purpose: 'WITHDRAW',
        allowedMethods: 'PIN',
      );

      setState(() => _isSubmitting = false);
      if (!mounted) return;

      TransactionModel? completedTxn;
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực rút tiền',
        subtitle: 'Nhập mã PIN để rút ${_formatCurrency(amount)} về ${_selectedBankLink!.bankName ?? _selectedBankLink!.bankCode ?? "ngân hàng"}',
        onConfirm: (pin) async {
          final challengeRes = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
          );

          final authToken = challengeRes.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          completedTxn = await ref.read(transactionsProvider.notifier).executeWithdraw(
            bankLinkId: _selectedBankLink!.id,
            amount: amount,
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
    final bankLinksState = ref.watch(bankLinksProvider);
    final bankLinks = bankLinksState.links;
    final amount = _parsedAmount;
    final balanceAfter = availableBalance - amount;

    if (_selectedBankLink == null && bankLinks.isNotEmpty) {
      _selectedBankLink = bankLinks.first;
    }

    final canSubmit = _selectedBankLink != null && amount > 0 && amount <= availableBalance && !_isSubmitting;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rút tiền về ngân hàng'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Available Balance Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Số dư khả dụng hiện có:', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                  Text(
                    _formatCurrency(availableBalance),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Bank Destination Section
            const Text('Tài khoản ngân hàng nhận tiền', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),

            if (bankLinksState.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (bankLinks.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.account_balance_rounded, size: 40, color: Colors.grey),
                    const SizedBox(height: 8),
                    const Text('Chưa có tài khoản ngân hàng nào để rút tiền', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LinkBankScreen()));
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Liên kết ngân hàng ngay'),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<BankLinkModel>(
                    value: _selectedBankLink,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, color: AppTheme.primaryColor),
                    items: bankLinks.map((link) {
                      return DropdownMenuItem<BankLinkModel>(
                        value: link,
                        child: Row(
                          children: [
                            const Icon(Icons.account_balance_rounded, color: AppTheme.primaryColor, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    link.bankName ?? link.bankCode ?? 'Ngân hàng',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  Text(
                                    link.accountNumberMasked,
                                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (link) {
                      setState(() => _selectedBankLink = link);
                    },
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Amount Input
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Số tiền rút', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                InkWell(
                  onTap: availableBalance > 0
                      ? () {
                          _amountController.text = availableBalance.toString();
                          setState(() {});
                        }
                      : null,
                  child: const Text(
                    'Rút tất cả',
                    style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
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
            const SizedBox(height: 24),

            // Summary Card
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
                      Text('Phí rút tiền:', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                      const Text('Miễn phí (0 đ)', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Khả dụng sau khi rút:', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                      Text(
                        _formatCurrency(balanceAfter >= 0 ? balanceAfter : 0),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: balanceAfter < 0 ? AppTheme.errorColor : const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Số tiền chuyển về TK:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(
                        _formatCurrency(amount),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primaryColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Submit Button
            ElevatedButton(
              onPressed: canSubmit ? _handleWithdraw : null,
              child: _isSubmitting
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Rút tiền ngay'),
            ),
          ],
        ),
      ),
    );
  }
}
