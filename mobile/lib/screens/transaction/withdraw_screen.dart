import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bank_link.dart';
import '../../models/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bank_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';
import '../bank/link_bank_screen.dart';
import 'transaction_detail_screen.dart';

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  static const int _minAmount = 10000;

  final _amountController = TextEditingController();
  String? _selectedBankLinkId;
  bool _isSubmitting = false;

  final List<int> _quickAmounts = [100000, 500000, 1000000, 2000000];
  final List<String> _quickLabels = ['100k', '500k', '1tr', '2tr'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(bankLinksProvider.notifier).fetchBankLinks();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _formatCurrency(int amount) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(amount)} đ';
  }

  String _formatNumber(int amount) {
    return NumberFormat('#,###', 'vi_VN').format(amount);
  }

  int get _parsedAmount {
    final clean = _amountController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('đ', '')
        .trim();
    return int.tryParse(clean) ?? 0;
  }

  BankLinkModel? _resolveSelectedLink(List<BankLinkModel> links) {
    if (_selectedBankLinkId == null) return null;
    for (final link in links) {
      if (link.id == _selectedBankLinkId) return link;
    }
    return null;
  }

  String? _amountError(int amount, int availableBalance) {
    if (_amountController.text.trim().isEmpty) return null;
    if (amount < _minAmount) {
      return 'Số tiền rút tối thiểu là ${_formatCurrency(_minAmount)}';
    }
    if (amount > availableBalance) {
      return 'Số dư khả dụng không đủ để rút số tiền này';
    }
    return null;
  }

  void _onQuickAmountSelected(int amount) {
    _amountController.text = _formatNumber(amount);
    setState(() {});
  }

  Future<void> _openLinkBankScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LinkBankScreen()),
    );
    if (mounted) {
      await ref.read(bankLinksProvider.notifier).fetchBankLinks();
    }
  }

  Future<bool?> _showConfirmSheet({
    required BankLinkModel bankLink,
    required int amount,
    required int availableBalance,
  }) {
    final bankName = bankLink.bankName ?? bankLink.bankCode ?? 'Ngân hàng';
    final balanceAfter = (availableBalance - amount) >= 0 ? availableBalance - amount : 0;

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppTheme.surface0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Xác nhận rút tiền',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            MockupCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  mockupKeyValue('Ngân hàng nhận', bankName),
                  const SizedBox(height: 8),
                  mockupKeyValue('Số tài khoản', bankLink.accountNumberMasked),
                  const SizedBox(height: 8),
                  mockupKeyValue('Số tiền rút', _formatCurrency(amount)),
                  const SizedBox(height: 8),
                  mockupKeyValue('Phí rút tiền', '0 đ'),
                  const Divider(height: 16, color: AppTheme.border),
                  mockupKeyValue('Số dư sau khi rút', _formatCurrency(balanceAfter)),
                  const SizedBox(height: 8),
                  mockupKeyValue(
                    'Thực nhận',
                    _formatCurrency(amount),
                    isEmphasized: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: MockupSecondaryButton(
                    label: 'Hủy',
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: MockupPrimaryButton(
                    label: 'Xác thực PIN',
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleWithdraw(BankLinkModel? selectedBankLink, int availableBalance) async {
    if (selectedBankLink == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ngân hàng nhận tiền trước')),
      );
      return;
    }

    final amount = _parsedAmount;
    final err = _amountError(amount, availableBalance);
    if (amount <= 0 || err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Vui lòng nhập số tiền rút hợp lệ')),
      );
      return;
    }

    final confirmed = await _showConfirmSheet(
      bankLink: selectedBankLink,
      amount: amount,
      availableBalance: availableBalance,
    );
    if (confirmed != true || !mounted) return;

    final user = ref.read(authStateProvider).user;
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

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      TransactionModel? completedTxn;
      final bankName = selectedBankLink.bankName ?? selectedBankLink.bankCode ?? 'ngân hàng';
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực rút tiền',
        subtitle: 'Nhập mã PIN để rút ${_formatCurrency(amount)} về $bankName',
        onConfirm: (pin) async {
          final challengeRes = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
          );

          if (challengeRes.status != 'VERIFIED') {
            throw Exception(
              'Xác thực PIN thất bại (${challengeRes.remainingAttempts} lần thử lại)',
            );
          }

          completedTxn = await ref.read(transactionsProvider.notifier).executeWithdraw(
                bankLinkId: selectedBankLink.id,
                amount: amount,
                authToken: challengeRes.authToken ?? challenge.id,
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
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi rút tiền: ${e.toString().replaceAll('Exception:', '').trim()}'),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final availableBalance = walletState.wallet?.availableBalance ?? 0;
    final bankLinksState = ref.watch(bankLinksProvider);
    final bankLinks = bankLinksState.links;
    final selectedLink = _resolveSelectedLink(bankLinks);

    final amount = _parsedAmount;
    final amtError = _amountError(amount, availableBalance);
    final balanceAfter = availableBalance - amount;
    final canSubmit =
        selectedLink != null && amount >= _minAmount && amtError == null && !_isSubmitting;

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Rút tiền về ngân hàng',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Balance banner card
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: mockupKeyValue(
                  'Số dư khả dụng',
                  _formatCurrency(availableBalance),
                  isEmphasized: true,
                ),
              ),
              const SizedBox(height: 10),

              // Step 1: Select linked destination bank
              const MockupSectionTitle(title: '1. Chọn ngân hàng nhận tiền'),
              const SizedBox(height: 4),

              if (bankLinksState.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (bankLinks.isEmpty)
                MockupCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.account_balance_rounded, size: 20, color: AppTheme.textWarning),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Chưa có tài khoản ngân hàng liên kết nào để rút tiền.',
                              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      MockupSecondaryButton(
                        label: '+ Liên kết ngân hàng ngay',
                        onPressed: _openLinkBankScreen,
                      ),
                    ],
                  ),
                )
              else ...[
                ...bankLinks.map((link) {
                  final isSelected = selectedLink?.id == link.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: MockupCard(
                      isSelected: isSelected,
                      onTap: () => setState(() => _selectedBankLinkId = link.id),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppTheme.bgAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.account_balance,
                              size: 14,
                              color: AppTheme.textAccent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  link.bankName ?? link.bankCode ?? 'Ngân hàng',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  link.accountNumberMasked,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: AppTheme.fillAccent,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _openLinkBankScreen,
                    icon: const Icon(Icons.add_circle_outline, size: 15, color: AppTheme.textAccent),
                    label: const Text(
                      'Liên kết thêm ngân hàng',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.textAccent),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 10),

              // Step 2: Amount (strictly gated on selectedLink != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const MockupSectionTitle(title: '2. Nhập số tiền rút'),
                  if (selectedLink != null && availableBalance > 0)
                    InkWell(
                      onTap: () {
                        _amountController.text = _formatNumber(availableBalance);
                        setState(() {});
                      },
                      child: const Text(
                        'Rút tất cả',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textAccent,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),

              if (selectedLink == null)
                mockupWarningBanner(
                  'Vui lòng chọn tài khoản ngân hàng nhận tiền ở Bước 1 trước khi nhập số tiền.',
                )
              else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surface0,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: amtError != null ? AppTheme.textDanger : AppTheme.borderStrong,
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            hintText: 'Tối thiểu 10.000',
                            hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const Text(
                        'đ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (amtError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 2),
                    child: Text(
                      amtError,
                      style: const TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                    ),
                  ),

                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_quickAmounts.length, (index) {
                    final amt = _quickAmounts[index];
                    final label = _quickLabels[index];
                    final isSelected = amount == amt;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: index == 0 ? 0 : 3,
                          right: index == _quickAmounts.length - 1 ? 0 : 3,
                        ),
                        child: MockupChip(
                          label: label,
                          isSelected: isSelected,
                          onTap: () => _onQuickAmountSelected(amt),
                        ),
                      ),
                    );
                  }),
                ),
              ],

              const SizedBox(height: 12),

              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  children: [
                    mockupKeyValue('Phí rút tiền', 'Miễn phí (0 đ)'),
                    const SizedBox(height: 6),
                    mockupKeyValue(
                      'Số dư khả dụng sau rút',
                      _formatCurrency(balanceAfter >= 0 ? balanceAfter : 0),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              MockupPrimaryButton(
                label: 'Tiếp tục',
                isLoading: _isSubmitting,
                onPressed: canSubmit ? () => _handleWithdraw(selectedLink, availableBalance) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
