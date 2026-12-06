import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../features/bnpl/models/bnpl_profile_model.dart';
import '../../features/bnpl/providers/bnpl_provider.dart';
import '../../models/bank.dart';
import '../../models/recipient.dart';
import '../../models/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bank_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../repositories/transaction_repository.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';
import 'transfer_result_screen.dart';

enum _TransferChannel { wallet, bank }

class _WalletOption {
  final String code;
  final String name;
  final String desc;
  const _WalletOption(this.code, this.name, this.desc);
}

class TransferScreen extends ConsumerStatefulWidget {
  final String initialFundingSource;

  const TransferScreen({
    super.key,
    this.initialFundingSource = 'MAIN_WALLET',
  });

  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  final _accountController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  _TransferChannel _channel = _TransferChannel.wallet;
  late String _fundingSource;

  final List<_WalletOption> _walletOptions = const [
    _WalletOption('INTERNAL', 'Ví nội bộ', 'Chuyển nhanh 24/7 miễn phí'),
    _WalletOption('MOMO', 'Ví MoMo', 'Chuyển liên kết ví MoMo'),
    _WalletOption('ZALOPAY', 'ZaloPay', 'Chuyển liên kết ví ZaloPay'),
    _WalletOption('VNPAY', 'VNPay', 'Chuyển liên kết ví VNPay'),
  ];
  late _WalletOption _selectedWallet;

  final List<BankModel> _fallbackBanks = [
    BankModel(id: 'bank-vcb', code: 'VCB', name: 'Vietcombank', isSupported: true, sortOrder: 1),
    BankModel(id: 'bank-tcb', code: 'TCB', name: 'Techcombank', isSupported: true, sortOrder: 2),
    BankModel(id: 'bank-bidv', code: 'BIDV', name: 'BIDV', isSupported: true, sortOrder: 3),
    BankModel(id: 'bank-mb', code: 'MB', name: 'MB Bank', isSupported: true, sortOrder: 4),
    BankModel(id: 'bank-vpb', code: 'VPB', name: 'VPBank', isSupported: true, sortOrder: 5),
    BankModel(id: 'bank-acb', code: 'ACB', name: 'ACB', isSupported: true, sortOrder: 6),
    BankModel(id: 'bank-tpb', code: 'TPB', name: 'TPBank', isSupported: true, sortOrder: 7),
  ];
  BankModel? _selectedBank;

  Timer? _debounceTimer;
  bool _isLookingUp = false;
  RecipientModel? _recipient;
  String? _formatError;
  String? _lookupError;
  bool _isSubmitting = false;

  int _selectedCategoryIndex = 0;
  final List<String> _categories = ['Ăn uống', 'Di chuyển', 'Khác'];
  final List<int> _quickAmounts = [100000, 500000, 1000000, 2000000];
  final List<String> _quickLabels = ['100k', '500k', '1tr', '2tr'];

  static final RegExp _vnPhoneRegex = RegExp(r'^0[35789]\d{8}$');
  static final RegExp _bankAccountRegex = RegExp(r'^\d{6,19}$');

  bool get _isInternalWalletTransfer =>
      _channel == _TransferChannel.wallet && _selectedWallet.code == 'INTERNAL';

  @override
  void initState() {
    super.initState();
    _selectedWallet = _walletOptions.first;
    _fundingSource = widget.initialFundingSource == 'BNPL' ? 'BNPL' : 'MAIN_WALLET';
    _accountController.addListener(_onAccountChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _accountController.removeListener(_onAccountChanged);
    _accountController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _hasSelectedProvider =>
      _channel == _TransferChannel.wallet || _selectedBank != null;

  bool get _isAccountFormatValid {
    final text = _accountController.text.replaceAll(' ', '').trim();
    if (text.isEmpty || !_hasSelectedProvider) return false;
    if (_channel == _TransferChannel.wallet) {
      return _vnPhoneRegex.hasMatch(text);
    } else {
      return _bankAccountRegex.hasMatch(text);
    }
  }

  bool get _isAccountVerified =>
      _hasSelectedProvider &&
      _isAccountFormatValid &&
      !_isLookingUp &&
      _lookupError == null &&
      _recipient != null;

  int get _parsedAmount {
    final clean = _amountController.text.replaceAll('.', '').replaceAll(',', '').replaceAll('đ', '').trim();
    return int.tryParse(clean) ?? 0;
  }

  String _formatCurrency(int amount) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(amount)}đ';
  }

  void _onChannelChanged(_TransferChannel nextChannel) {
    if (_channel == nextChannel) return;
    _debounceTimer?.cancel();
    setState(() {
      _channel = nextChannel;
      if (!_isInternalWalletTransfer) {
        _fundingSource = 'MAIN_WALLET';
      }
      _accountController.clear();
      _amountController.clear();
      _recipient = null;
      _formatError = null;
      _lookupError = null;
      _isLookingUp = false;
    });
  }

  void _onProviderChanged({ _WalletOption? wallet, BankModel? bank }) {
    _debounceTimer?.cancel();
    setState(() {
      if (wallet != null) _selectedWallet = wallet;
      if (bank != null) _selectedBank = bank;
      if (!_isInternalWalletTransfer) {
        _fundingSource = 'MAIN_WALLET';
      }
      _recipient = null;
      _lookupError = null;
      _isLookingUp = false;
    });
    _validateAndLookup(_accountController.text);
  }

  void _onAccountChanged() {
    _validateAndLookup(_accountController.text);
  }

  void _validateAndLookup(String raw) {
    _debounceTimer?.cancel();
    final text = raw.replaceAll(' ', '').trim();

    if (!_hasSelectedProvider) {
      setState(() {
        _recipient = null;
        _lookupError = null;
        _formatError = text.isNotEmpty ? 'Vui lòng chọn ngân hàng nhận trước' : null;
      });
      return;
    }

    if (text.isEmpty) {
      setState(() {
        _recipient = null;
        _formatError = null;
        _lookupError = null;
        _isLookingUp = false;
      });
      return;
    }

    if (_channel == _TransferChannel.wallet) {
      if (!_vnPhoneRegex.hasMatch(text)) {
        setState(() {
          _recipient = null;
          _lookupError = null;
          _isLookingUp = false;
          _formatError = 'SĐT phải gồm 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09';
        });
        return;
      }
    } else {
      if (!_bankAccountRegex.hasMatch(text)) {
        setState(() {
          _recipient = null;
          _lookupError = null;
          _isLookingUp = false;
          _formatError = 'Số tài khoản ngân hàng phải gồm 6–19 chữ số';
        });
        return;
      }
    }

    // Format is valid
    setState(() {
      _formatError = null;
      _lookupError = null;
      _isLookingUp = true;
      _recipient = null;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _performLookup(text);
    });
  }

  Future<void> _performLookup(String accountOrPhone) async {
    if (_channel == _TransferChannel.wallet && _selectedWallet.code == 'INTERNAL') {
      try {
        final repo = ref.read(transactionRepositoryProvider);
        final res = await repo.lookupRecipient(accountOrPhone);
        if (!mounted) return;
        setState(() {
          _recipient = res;
          _isLookingUp = false;
          _lookupError = null;
        });
      } catch (e) {
        if (!mounted) return;
        final errText = e.toString().replaceAll('Exception:', '').trim();
        final isNetworkDown = errText.contains('SocketException') ||
            errText.contains('XMLHttpRequest') ||
            errText.contains('connection error') ||
            errText.contains('Failed host lookup') ||
            errText.contains('refused');
        if (isNetworkDown) {
          // Offline/mock mode fallback when format is valid
          setState(() {
            _recipient = RecipientModel(
              recipientId: 'local-$accountOrPhone',
              fullName: 'Người nhận (${accountOrPhone.substring(0, 4)}***${accountOrPhone.substring(7)})',
              phoneMasked: '${_selectedWallet.name} · $accountOrPhone',
            );
            _isLookingUp = false;
            _lookupError = null;
          });
        } else {
          setState(() {
            _recipient = null;
            _isLookingUp = false;
            _lookupError = errText.isNotEmpty ? errText : 'Không tìm thấy ví người nhận';
          });
        }
      }
    } else {
      // External Wallet or Bank account format verified
      await Future.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      final channelName = _channel == _TransferChannel.wallet
          ? _selectedWallet.name
          : (_selectedBank?.name ?? 'Ngân hàng');
      final masked = accountOrPhone.length > 4
          ? '${'*' * (accountOrPhone.length - 4)}${accountOrPhone.substring(accountOrPhone.length - 4)}'
          : accountOrPhone;
      setState(() {
        _recipient = RecipientModel(
          recipientId: 'ext-$accountOrPhone',
          fullName: 'Tài khoản $channelName',
          phoneMasked: '$channelName · $masked',
        );
        _isLookingUp = false;
        _lookupError = null;
      });
    }
  }

  void _showBankPickerSheet(List<BankModel> banks) {
    String queryText = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final query = queryText.trim().toLowerCase();
          final filtered = banks.where((b) {
            return b.name.toLowerCase().contains(query) ||
                b.code.toLowerCase().contains(query);
          }).toList();

          return SizedBox(
            height: 440,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Chọn ngân hàng người nhận',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.surface2,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, size: 16, color: AppTheme.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            onChanged: (val) => setSheetState(() => queryText = val),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              hintText: 'Tìm theo tên hoặc mã ngân hàng (VCB, TCB...)',
                              hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final bank = filtered[index];
                        final isSelected = _selectedBank?.code == bank.code;
                        return MockupListRow(
                          icon: Icons.account_balance,
                          title: bank.name,
                          subtitle: bank.code,
                          trailing: isSelected
                              ? const Icon(Icons.check_circle, size: 16, color: AppTheme.fillAccent)
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            _onProviderChanged(bank: bank);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleConfirmStep() async {
    if (!_isAccountVerified) return;

    final amount = _parsedAmount;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền hợp lệ')),
      );
      return;
    }

    if (amount > 20000000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Số tiền vượt hạn mức 20.000.000đ mỗi lần')),
      );
      return;
    }

    final effectiveFunding = _isInternalWalletTransfer ? _fundingSource : 'MAIN_WALLET';
    if (effectiveFunding == 'BNPL') {
      final bnplProfile = ref.read(bnplProfileProvider).valueOrNull;
      if (bnplProfile == null || !bnplProfile.isActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ví trả sau chưa kích hoạt hoặc đang bị tạm khóa'),
            backgroundColor: AppTheme.textDanger,
          ),
        );
        return;
      }
      if (amount > bnplProfile.availableLimit) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hạn mức khả dụng Ví trả sau không đủ để thực hiện giao dịch'),
            backgroundColor: AppTheme.textDanger,
          ),
        );
        return;
      }
    } else {
      final wallet = ref.read(walletProvider).wallet;
      if (wallet != null && amount > wallet.availableBalance) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Số dư khả dụng không đủ để thực hiện giao dịch'),
            backgroundColor: AppTheme.textDanger,
          ),
        );
        return;
      }
    }

    final recipientName = _recipient?.fullName ?? 'Người nhận';
    final channelLabel = _channel == _TransferChannel.wallet
        ? _selectedWallet.name
        : (_selectedBank?.name ?? 'Ngân hàng');
    final accountClean = _accountController.text.replaceAll(' ', '').trim();
    final noteText = _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : 'Chuyển tiền ${_categories[_selectedCategoryIndex]}';

    // Step 4A: Confirmation Sheet
    final proceed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface2,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Xác nhận chuyển tiền',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 14),
            MockupCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                children: [
                  mockupKeyValue(
                    'Nguồn tiền',
                    effectiveFunding == 'BNPL' ? 'Ví trả sau (BNPL)' : 'Ví chính',
                  ),
                  const SizedBox(height: 6),
                  mockupKeyValue('Kênh / Ngân hàng', channelLabel),
                  const SizedBox(height: 6),
                  mockupKeyValue('Số TK / SĐT', accountClean),
                  const SizedBox(height: 6),
                  mockupKeyValue('Người nhận', recipientName),
                  const SizedBox(height: 6),
                  mockupKeyValue('Số tiền', _formatCurrency(amount)),
                  const SizedBox(height: 6),
                  mockupKeyValue('Phí', '0đ'),
                  const Divider(height: 14, color: AppTheme.border),
                  mockupKeyValue('Tổng trừ', _formatCurrency(amount), isEmphasized: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            MockupPrimaryButton(
              label: 'Nhập mã PIN xác nhận',
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );

    if (proceed != true || !mounted) return;

    // Step 4B: Challenge & PIN Verification
    final user = ref.read(authStateProvider).user;
    final userId = user?.id ?? '';

    setState(() => _isSubmitting = true);

    try {
      final challengeRepo = ref.read(challengeRepositoryProvider);
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'TRANSFER',
        subjectId: userId,
        purpose: 'TRANSFER',
        allowedMethods: 'PIN',
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      TransactionModel? completedTxn;
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Nhập mã PIN',
        subtitle: 'Xác nhận chuyển ${_formatCurrency(amount)} đến $recipientName',
        onConfirm: (pin) async {
          final challengeRes = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
          );

          if (challengeRes.status != 'VERIFIED') {
            throw Exception('Xác thực PIN thất bại. Vui lòng thử lại.');
          }

          final authToken = challengeRes.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          completedTxn = await ref.read(transactionsProvider.notifier).executeTransfer(
                recipientPhone: accountClean,
                amount: amount,
                note: noteText,
                authToken: authToken,
                fundingSource: effectiveFunding,
              );
        },
      );

      if (pinResult == true && completedTxn != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => TransferResultScreen(
              transaction: completedTxn,
              recipientName: recipientName,
              recipientChannel: channelLabel,
              recipientAccount: accountClean,
              amount: amount,
              note: noteText,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Không thể thực hiện giao dịch: ${e.toString().replaceAll('Exception:', '').trim()}',
          ),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportedBanksAsync = ref.watch(supportedBanksProvider);
    final banks = supportedBanksAsync.maybeWhen(
      data: (list) => list.isNotEmpty ? list : _fallbackBanks,
      orElse: () => _fallbackBanks,
    );
    final wallet = ref.watch(walletProvider).wallet;
    final bnplProfileAsync = ref.watch(bnplProfileProvider);
    final BnplProfileModel? bnplProfile = bnplProfileAsync.valueOrNull;
    final bool isBnplUsable = bnplProfile != null && bnplProfile.isActive;
    final String effectiveFunding =
        (_isInternalWalletTransfer && _fundingSource == 'BNPL') ? 'BNPL' : 'MAIN_WALLET';
    final int? availableBalance = effectiveFunding == 'BNPL'
        ? (isBnplUsable ? bnplProfile.availableLimit : 0)
        : wallet?.availableBalance;
    final amount = _parsedAmount;
    final isOverBalance = availableBalance != null && amount > availableBalance;
    final isOverSingleLimit = amount > 20000000;
    final canContinue = _isAccountVerified &&
        amount > 0 &&
        !isOverBalance &&
        !isOverSingleLimit &&
        !(effectiveFunding == 'BNPL' && !isBnplUsable) &&
        !_isSubmitting;

    final initials = (_recipient?.fullName ?? 'NN')
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Chuyển tiền',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // STEP 1: Chọn ngân hàng hoặc loại ví người nhận
              const MockupSectionTitle(title: '1. Chọn kênh / đối tác nhận'),
              Row(
                children: [
                  Expanded(
                    child: MockupChip(
                      label: 'Ví điện tử',
                      isSelected: _channel == _TransferChannel.wallet,
                      onTap: () => _onChannelChanged(_TransferChannel.wallet),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MockupChip(
                      label: 'Ngân hàng',
                      isSelected: _channel == _TransferChannel.bank,
                      onTap: () => _onChannelChanged(_TransferChannel.bank),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (_channel == _TransferChannel.wallet) ...[
                // Wallet provider selector
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _walletOptions.map((w) {
                      final isSel = _selectedWallet.code == w.code;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: MockupChip(
                          label: w.name,
                          isSelected: isSel,
                          onTap: () => _onProviderChanged(wallet: w),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ] else ...[
                // Bank selector field (.in)
                MockupCard(
                  onTap: () => _showBankPickerSheet(banks),
                  isSelected: _selectedBank != null,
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
                        child: const Icon(Icons.account_balance, size: 14, color: AppTheme.textAccent),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedBank?.name ?? 'Chọn ngân hàng người nhận',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedBank != null ? FontWeight.w500 : FontWeight.normal,
                                color: _selectedBank != null ? AppTheme.textPrimary : AppTheme.textMuted,
                              ),
                            ),
                            if (_selectedBank != null)
                              Text(
                                _selectedBank!.code,
                                style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.textSecondary),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 10),

              // STEP 2: Nhập số tài khoản / SĐT tương ứng + Validate định dạng
              MockupSectionTitle(
                title: _channel == _TransferChannel.wallet
                    ? '2. Nhập số điện thoại (${_selectedWallet.name})'
                    : '2. Nhập số tài khoản ngân hàng',
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _hasSelectedProvider ? AppTheme.surface2 : AppTheme.surface1,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _formatError != null || _lookupError != null
                        ? AppTheme.textDanger
                        : _isAccountVerified
                            ? AppTheme.textSuccess
                            : AppTheme.borderStrong,
                    width: _isAccountVerified || _formatError != null ? 1.0 : 0.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _channel == _TransferChannel.wallet ? Icons.phone_outlined : Icons.credit_card_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _accountController,
                        enabled: _hasSelectedProvider,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(_channel == _TransferChannel.wallet ? 10 : 19),
                        ],
                        style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: _channel == _TransferChannel.wallet
                              ? 'Ví dụ: 0901234567'
                              : (_selectedBank == null
                                  ? 'Vui lòng chọn ngân hàng trước'
                                  : 'Nhập 6–19 chữ số tài khoản'),
                          hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ),
                    ),
                    if (_isLookingUp)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.fillAccent),
                      )
                    else if (_isAccountVerified)
                      const Icon(Icons.check_circle, size: 16, color: AppTheme.textSuccess),
                  ],
                ),
              ),

              if (_formatError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _formatError!,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                ),
              ] else if (_lookupError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _lookupError!,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                ),
              ],

              const SizedBox(height: 8),

              // Verified Recipient Card (.cd)
              if (_isAccountVerified && _recipient != null)
                MockupCard(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppTheme.bgAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textAccent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _recipient!.fullName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              _recipient!.phoneMasked,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.check_circle, size: 16, color: AppTheme.textSuccess),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              // Chọn nguồn tiền (Ví chính hoặc Ví trả sau BNPL nếu là ví nội bộ)
              const MockupSectionTitle(title: 'Nguồn tiền thanh toán'),
              const SizedBox(height: 4),
              if (_isInternalWalletTransfer)
                Row(
                  children: [
                    Expanded(
                      child: MockupCard(
                        isSelected: effectiveFunding == 'MAIN_WALLET',
                        onTap: () => setState(() => _fundingSource = 'MAIN_WALLET'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ví chính',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              wallet != null ? _formatCurrency(wallet.availableBalance) : '--',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MockupCard(
                        isSelected: effectiveFunding == 'BNPL',
                        onTap: () {
                          if (isBnplUsable) {
                            setState(() => _fundingSource = 'BNPL');
                          } else if (bnplProfile == null) {
                            Navigator.pushNamed(context, '/bnpl/register');
                          } else {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Ví trả sau đang bị tạm khóa do quá hạn'),
                                  backgroundColor: AppTheme.textDanger,
                                ),
                              );
                          }
                        },
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ví trả sau (BNPL)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isBnplUsable
                                  ? _formatCurrency(bnplProfile.availableLimit)
                                  : (bnplProfile?.isRestricted == true
                                      ? 'Bị tạm khóa'
                                      : 'Chưa kích hoạt'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: isBnplUsable
                                    ? AppTheme.textAccent
                                    : AppTheme.textWarning,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              else
                MockupCard(
                  isSelected: true,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ví chính',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            wallet != null
                                ? 'Khả dụng: ${_formatCurrency(wallet.availableBalance)}'
                                : 'Đang tải...',
                            style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      const Flexible(
                        child: Text(
                          'BNPL chỉ hỗ trợ ví nội bộ',
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              // STEP 3: Nhập số tiền & lời nhắn (chỉ mở khóa khi _isAccountVerified == true)
              MockupSectionTitle(
                title: '3. Số tiền & nội dung',
                trailing: availableBalance != null
                    ? Text(
                        '${effectiveFunding == 'BNPL' ? 'Hạn mức BNPL' : 'Khả dụng'}: ${_formatCurrency(availableBalance)}',
                        style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                      )
                    : null,
              ),

              if (!_isAccountVerified)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.surface1,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border, width: 0.5),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: AppTheme.textMuted),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Chọn ngân hàng/ví và nhập đúng SĐT/STK để mở khóa nhập số tiền',
                          style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),

              IgnorePointer(
                ignoring: !_isAccountVerified,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _isAccountVerified ? 1.0 : 0.45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Amount Field
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface2,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (isOverBalance || isOverSingleLimit)
                                ? AppTheme.textDanger
                                : AppTheme.borderStrong,
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _amountController,
                                enabled: _isAccountVerified,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  border: InputBorder.none,
                                  hintText: 'Nhập số tiền chuyển',
                                  hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const Text('đ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),

                      if (isOverBalance) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Số tiền vượt quá số dư khả dụng',
                          style: TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                        ),
                      ] else if (isOverSingleLimit) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Tối đa 20.000.000đ mỗi lần giao dịch',
                          style: TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Quick amount chips
                      Row(
                        children: List.generate(_quickAmounts.length, (i) {
                          final amt = _quickAmounts[i];
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: i == 0 ? 0 : 3,
                                right: i == _quickAmounts.length - 1 ? 0 : 3,
                              ),
                              child: MockupChip(
                                label: _quickLabels[i],
                                isSelected: amount == amt,
                                onTap: () {
                                  _amountController.text = NumberFormat('#,###', 'vi_VN').format(amt);
                                  setState(() {});
                                },
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 8),

                      // Field: Lời nhắn
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface2,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 16, color: AppTheme.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _noteController,
                                enabled: _isAccountVerified,
                                style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  border: InputBorder.none,
                                  hintText: 'Nhập nội dung chuyển tiền',
                                  hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Category chips
                      Row(
                        children: List.generate(_categories.length, (index) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: MockupChip(
                              label: _categories[index],
                              isSelected: _selectedCategoryIndex == index,
                              onTap: () => setState(() => _selectedCategoryIndex = index),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Tối đa 20.000.000đ mỗi lần',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Primary CTA: Tiếp tục
              MockupPrimaryButton(
                label: 'Tiếp tục',
                isLoading: _isSubmitting,
                onPressed: canContinue ? _handleConfirmStep : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
