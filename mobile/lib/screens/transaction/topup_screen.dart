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
import '../../repositories/challenge_repository.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';
import '../bank/link_bank_screen.dart';
import 'transaction_detail_screen.dart';

class TopupScreen extends ConsumerStatefulWidget {
  const TopupScreen({super.key});

  @override
  ConsumerState<TopupScreen> createState() => _TopupScreenState();
}

class _TopupScreenState extends ConsumerState<TopupScreen> {
  static const int _minAmount = 10000;
  static const int _dailyRemainingLimit = 49500000;
  static final RegExp _bankAccountRegex = RegExp(r'^\d{6,19}$');

  static const List<Map<String, String>> _fallbackBanks = [
    {'code': 'VCB', 'name': 'Vietcombank'},
    {'code': 'TCB', 'name': 'Techcombank'},
    {'code': 'MB', 'name': 'MB Bank'},
    {'code': 'ACB', 'name': 'ACB'},
    {'code': 'BIDV', 'name': 'BIDV'},
    {'code': 'VTB', 'name': 'VietinBank'},
    {'code': 'TPB', 'name': 'TPBank'},
  ];

  // 'LINKED' = Ngân hàng liên kết, 'OTHER' = Ngân hàng khác
  String _sourceMode = 'LINKED';
  String? _selectedBankLinkId;

  String? _otherBankCode;
  String? _otherBankName;
  final _otherAccountController = TextEditingController();
  bool _isOtherAccountValid = false;
  String? _otherAccountError;

  final _amountController = TextEditingController();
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
    _otherAccountController.dispose();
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

  bool _isSourceReady(BankLinkModel? selectedLink) {
    if (_sourceMode == 'LINKED') {
      return selectedLink != null;
    }
    return _otherBankCode != null && _isOtherAccountValid;
  }

  String? _amountError(int amount) {
    if (_amountController.text.trim().isEmpty) return null;
    if (amount < _minAmount) {
      return 'Số tiền nạp tối thiểu là ${_formatCurrency(_minAmount)}';
    }
    if (amount > _dailyRemainingLimit) {
      return 'Vượt hạn mức còn lại hôm nay (${_formatCurrency(_dailyRemainingLimit)})';
    }
    return null;
  }

  void _onSourceModeChanged(String mode) {
    if (_sourceMode == mode) return;
    setState(() {
      _sourceMode = mode;
      _amountController.clear();
    });
  }

  void _onOtherAccountChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isOtherAccountValid = false;
        _otherAccountError = null;
      });
      return;
    }
    final isValid = _bankAccountRegex.hasMatch(trimmed);
    setState(() {
      _isOtherAccountValid = isValid;
      _otherAccountError = isValid ? null : 'Số tài khoản ngân hàng gồm 6–19 chữ số';
      if (!isValid) {
        _amountController.clear();
      }
    });
  }

  void _onQuickSelect(int amount) {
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

  Future<void> _showOtherBankPicker() async {
    final supportedAsync = ref.read(supportedBanksProvider);
    final banks = supportedAsync.maybeWhen(
      data: (list) => list.isNotEmpty
          ? list
              .where((b) => b.isSupported)
              .map((b) => {'code': b.code, 'name': b.name})
              .toList()
          : _fallbackBanks,
      orElse: () => _fallbackBanks,
    );

    final picked = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = banks.where((b) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return (b['name'] ?? '').toLowerCase().contains(q) ||
                  (b['code'] ?? '').toLowerCase().contains(q);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 14,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 14,
              ),
              child: SizedBox(
                height: 360,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Chọn ngân hàng nguồn',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.surface2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                      ),
                      child: TextField(
                        autofocus: false,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Tìm tên hoặc mã ngân hàng...',
                          hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          icon: Icon(Icons.search, size: 16, color: AppTheme.textSecondary),
                        ),
                        onChanged: (v) => setModalState(() => query = v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final b = filtered[idx];
                          final selected = b['code'] == _otherBankCode;
                          return MockupCard(
                            isSelected: selected,
                            onTap: () => Navigator.of(ctx).pop(b),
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
                                        b['name'] ?? '',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        b['code'] ?? '',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  const Icon(Icons.check_circle, size: 16, color: AppTheme.fillAccent),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _otherBankCode = picked['code'];
        _otherBankName = picked['name'];
      });
    }
  }

  Future<bool?> _showConfirmSheet({
    required String bankDisplayName,
    required String accountDisplay,
    required int amount,
  }) {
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
              'Xác nhận nạp tiền',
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
                  mockupKeyValue('Nguồn tiền', bankDisplayName),
                  const SizedBox(height: 8),
                  mockupKeyValue('Số tài khoản', accountDisplay),
                  const SizedBox(height: 8),
                  mockupKeyValue('Số tiền nạp', _formatCurrency(amount)),
                  const SizedBox(height: 8),
                  mockupKeyValue('Phí giao dịch', '0 đ'),
                  const Divider(height: 16, color: AppTheme.border),
                  mockupKeyValue(
                    'Tổng cộng',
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

  Future<void> _handleTopup(BankLinkModel? selectedLink) async {
    if (!_isSourceReady(selectedLink)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn nguồn ngân hàng hợp lệ trước')),
      );
      return;
    }

    final amount = _parsedAmount;
    final err = _amountError(amount);
    if (amount <= 0 || err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Vui lòng nhập số tiền nạp hợp lệ')),
      );
      return;
    }

    final bankName = _sourceMode == 'LINKED'
        ? (selectedLink?.bankName ?? selectedLink?.bankCode ?? 'Ngân hàng liên kết')
        : (_otherBankName ?? _otherBankCode ?? 'Ngân hàng');
    final accountDisplay = _sourceMode == 'LINKED'
        ? (selectedLink?.accountNumberMasked ?? '')
        : _otherAccountController.text.trim();

    final confirmed = await _showConfirmSheet(
      bankDisplayName: bankName,
      accountDisplay: accountDisplay,
      amount: amount,
    );
    if (confirmed != true || !mounted) return;

    final user = ref.read(authStateProvider).user;
    final userId = user?.id ?? '';

    setState(() => _isSubmitting = true);

    try {
      final challengeRepo = ref.read(challengeRepositoryProvider);
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'TOPUP',
        subjectId: userId,
        purpose: 'TOPUP',
        allowedMethods: 'PIN',
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      TransactionModel? completedTxn;
      final effectiveBankLinkId = _sourceMode == 'LINKED'
          ? selectedLink!.id
          : 'BANK_${_otherBankCode}_${_otherAccountController.text.trim()}';

      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực nạp tiền',
        subtitle: 'Nhập mã PIN để nạp ${_formatCurrency(amount)} từ $bankName',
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

          completedTxn = await ref.read(transactionsProvider.notifier).executeTopup(
                bankLinkId: effectiveBankLinkId,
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
          content: Text('Lỗi nạp tiền: ${e.toString().replaceAll('Exception:', '').trim()}'),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bankLinksState = ref.watch(bankLinksProvider);
    final bankLinks = bankLinksState.links;
    final selectedLink = _resolveSelectedLink(bankLinks);
    final sourceReady = _isSourceReady(selectedLink);
    final amount = _parsedAmount;
    final amtError = _amountError(amount);
    final canSubmit = sourceReady && amount >= _minAmount && amtError == null;

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Nạp tiền',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step 1: Chọn phương thức nguồn tiền
              const MockupSectionTitle(title: '1. Chọn nguồn tiền nạp'),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: MockupChip(
                      label: 'Ngân hàng liên kết',
                      isSelected: _sourceMode == 'LINKED',
                      onTap: () => _onSourceModeChanged('LINKED'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MockupChip(
                      label: 'Ngân hàng khác',
                      isSelected: _sourceMode == 'OTHER',
                      onTap: () => _onSourceModeChanged('OTHER'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (_sourceMode == 'LINKED') ...[
                if (bankLinksState.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else if (bankLinks.isEmpty)
                  MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.account_balance_outlined, size: 18, color: AppTheme.textWarning),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Bạn chưa liên kết ngân hàng nào. Vui lòng liên kết ngân hàng hoặc chọn "Ngân hàng khác".',
                                style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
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
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: _buildBankCard(
                        name: link.bankName ?? link.bankCode ?? 'Ngân hàng',
                        accountNumberMasked: link.accountNumberMasked,
                        isSelected: isSelected,
                        onTap: () => setState(() => _selectedBankLinkId = link.id),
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
              ] else ...[
                // Mode OTHER: Pick bank then enter STK
                MockupCard(
                  onTap: _showOtherBankPicker,
                  isSelected: _otherBankCode != null,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppTheme.bgAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.account_balance, size: 14, color: AppTheme.textAccent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _otherBankName ?? 'Chọn ngân hàng',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: _otherBankCode != null
                                    ? AppTheme.textPrimary
                                    : AppTheme.textMuted,
                              ),
                            ),
                            if (_otherBankCode != null)
                              Text(
                                'Mã ngân hàng: $_otherBankCode',
                                style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.textSecondary),
                    ],
                  ),
                ),
                if (_otherBankCode != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.surface0,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _otherAccountError != null
                            ? AppTheme.textDanger
                            : AppTheme.borderStrong,
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _otherAccountController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.textPrimary),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              hintText: 'Nhập số tài khoản nguồn (6–19 chữ số)',
                              hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                            onChanged: _onOtherAccountChanged,
                          ),
                        ),
                        if (_isOtherAccountValid)
                          const Icon(Icons.check_circle, size: 16, color: AppTheme.textSuccess),
                      ],
                    ),
                  ),
                  if (_otherAccountError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 2),
                      child: Text(
                        _otherAccountError!,
                        style: const TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                      ),
                    )
                  else if (_isOtherAccountValid)
                    const Padding(
                      padding: EdgeInsets.only(top: 4, left: 2),
                      child: Text(
                        'Định dạng tài khoản hợp lệ',
                        style: TextStyle(fontSize: 10.5, color: AppTheme.textSuccess),
                      ),
                    ),
                ],
              ],

              const SizedBox(height: 10),

              // Step 2: Số tiền (strictly gated on valid source)
              const MockupSectionTitle(title: '2. Nhập số tiền nạp'),
              const SizedBox(height: 4),

              if (!sourceReady)
                mockupWarningBanner(
                  'Vui lòng chọn ngân hàng nguồn và hoàn tất thông tin tài khoản ở Bước 1 trước khi nhập số tiền.',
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
                          onTap: () => _onQuickSelect(amt),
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
                    mockupKeyValue('Phí', '0đ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('Hạn mức tối thiểu', '10.000 đ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('Hạn mức còn hôm nay', _formatCurrency(_dailyRemainingLimit)),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              MockupPrimaryButton(
                label: 'Tiếp tục',
                isLoading: _isSubmitting,
                onPressed: canSubmit ? () => _handleTopup(selectedLink) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBankCard({
    required String name,
    required String accountNumberMasked,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return MockupCard(
      isSelected: isSelected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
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
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  accountNumberMasked,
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
    );
  }
}
