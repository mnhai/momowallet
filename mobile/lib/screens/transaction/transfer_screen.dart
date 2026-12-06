import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/utils/app_formatter.dart';
import '../../features/bnpl/models/bnpl_profile_model.dart';
import '../../features/bnpl/providers/bnpl_provider.dart';
import '../../models/recipient.dart';
import '../../models/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recent_recipients_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../repositories/transaction_repository.dart';
import '../../widgets/currency_input_field.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';
import 'transfer_result_screen.dart';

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

  late String _fundingSource;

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

  @override
  void initState() {
    super.initState();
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

  bool get _isAccountFormatValid {
    final text = _accountController.text.replaceAll(' ', '').trim();
    return text.isNotEmpty && _vnPhoneRegex.hasMatch(text);
  }

  bool get _isAccountVerified =>
      _isAccountFormatValid &&
      !_isLookingUp &&
      _lookupError == null &&
      _recipient != null;

  int get _parsedAmount => parseVndAmount(_amountController.text);

  String _formatCurrency(int amount) => AppFormatter.vnd(amount);

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'NN';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _onAccountChanged() {
    _validateAndLookup(_accountController.text);
  }

  void _validateAndLookup(String raw) {
    _debounceTimer?.cancel();
    final text = raw.replaceAll(' ', '').trim();

    if (text.isEmpty) {
      setState(() {
        _recipient = null;
        _formatError = null;
        _lookupError = null;
        _isLookingUp = false;
      });
      return;
    }

    if (!_vnPhoneRegex.hasMatch(text)) {
      setState(() {
        _recipient = null;
        _lookupError = null;
        _isLookingUp = false;
        _formatError = 'SĐT phải gồm 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09';
      });
      return;
    }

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

  void _selectRecentRecipient(RecentRecipient recent) {
    _debounceTimer?.cancel();
    _accountController.removeListener(_onAccountChanged);
    _accountController.value = TextEditingValue(
      text: recent.phone,
      selection: TextSelection.collapsed(offset: recent.phone.length),
    );
    _accountController.addListener(_onAccountChanged);

    setState(() {
      _formatError = null;
      _lookupError = null;
      _isLookingUp = true;
      _recipient = null;
    });
    _performLookup(recent.phone);
  }

  Future<void> _performLookup(String phone) async {
    try {
      final repo = ref.read(transactionRepositoryProvider);
      final res = await repo.lookupRecipient(phone);
      if (!mounted) return;
      setState(() {
        _recipient = res;
        _isLookingUp = false;
        _lookupError = null;
      });
      ref.read(recentRecipientsProvider.notifier).record(
            phone: phone,
            fullName: res.fullName,
            phoneMasked: res.phoneMasked,
          );
    } catch (e) {
      if (!mounted) return;
      final errText = e.toString().replaceAll('Exception:', '').trim();
      setState(() {
        _recipient = null;
        _isLookingUp = false;
        _lookupError = errText.isNotEmpty ? errText : 'Không tìm thấy ví người nhận';
      });
    }
  }

  Future<void> _handleConfirmStep() async {
    if (!_isAccountVerified) return;

    final amount = _parsedAmount;
    if (amount <= 0) {
      AppFeedback.showError(context, 'Vui lòng nhập số tiền hợp lệ');
      return;
    }

    if (amount > 20000000) {
      AppFeedback.showError(context, 'Số tiền vượt hạn mức 20.000.000đ mỗi lần');
      return;
    }

    if (_fundingSource == 'BNPL') {
      final bnplProfile = ref.read(bnplProfileProvider).valueOrNull;
      if (bnplProfile == null || !bnplProfile.isActive) {
        AppFeedback.showError(
          context,
          'Ví trả sau chưa kích hoạt hoặc đang bị tạm khóa',
        );
        return;
      }
      if (amount > bnplProfile.availableLimit) {
        AppFeedback.showError(
          context,
          'Hạn mức khả dụng Ví trả sau không đủ để thực hiện giao dịch',
        );
        return;
      }
    } else {
      final wallet = ref.read(walletProvider).wallet;
      if (wallet != null && amount > wallet.availableBalance) {
        AppFeedback.showError(
          context,
          'Số dư khả dụng không đủ để thực hiện giao dịch',
        );
        return;
      }
    }

    final recipientName = _recipient?.fullName ?? 'Người nhận';
    final accountClean = _accountController.text.replaceAll(' ', '').trim();
    final noteText = _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : 'Chuyển tiền ${_categories[_selectedCategoryIndex]}';

    // Step 4A: Confirmation Sheet
    final proceed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface2,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          14 + MediaQuery.of(ctx).padding.bottom,
        ),
        child: SingleChildScrollView(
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
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 14),
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    mockupKeyValue(
                      'Nguồn tiền',
                      _fundingSource == 'BNPL' ? 'Ví trả sau (BNPL)' : 'Ví chính',
                    ),
                    const SizedBox(height: 6),
                    mockupKeyValue('Kênh chuyển', 'Ví nội bộ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('SĐT người nhận', accountClean),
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
                fundingSource: _fundingSource,
              );
          ref.read(recentRecipientsProvider.notifier).record(
                phone: accountClean,
                fullName: recipientName,
                phoneMasked: _recipient?.phoneMasked,
              );
        },
      );

      if (pinResult == true && completedTxn != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => TransferResultScreen(
              transaction: completedTxn,
              recipientName: recipientName,
              recipientChannel: 'Ví nội bộ',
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
      AppFeedback.showError(
        context,
        'Không thể thực hiện giao dịch: ${e.toString().replaceAll('Exception:', '').trim()}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider).wallet;
    final bnplProfileAsync = ref.watch(bnplProfileProvider);
    final BnplProfileModel? bnplProfile = bnplProfileAsync.valueOrNull;
    final bool isBnplUsable = bnplProfile != null && bnplProfile.isActive;
    final int? availableBalance = _fundingSource == 'BNPL'
        ? (isBnplUsable ? bnplProfile.availableLimit : 0)
        : wallet?.availableBalance;
    final amount = _parsedAmount;
    final isOverBalance = availableBalance != null && amount > availableBalance;
    final isOverSingleLimit = amount > 20000000;
    final canContinue = _isAccountVerified &&
        amount > 0 &&
        !isOverBalance &&
        !isOverSingleLimit &&
        !(_fundingSource == 'BNPL' && !isBnplUsable) &&
        !_isSubmitting;

    final initials = _initials(_recipient?.fullName ?? '');
    final recentRecipients = ref.watch(recentRecipientsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Chuyển tiền ví nội bộ',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // STEP 1: Nhập SĐT người nhận (Ví nội bộ)
              const MockupSectionTitle(title: '1. Người nhận (Ví nội bộ)'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surface2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _formatError != null || _lookupError != null
                        ? AppTheme.textDanger
                        : _isAccountVerified
                            ? AppTheme.textSuccess
                            : AppTheme.borderStrong,
                    width: _isAccountVerified || _formatError != null || _lookupError != null ? 1.0 : 0.5,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 16, color: AppTheme.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _accountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          hintText: 'Nhập SĐT người nhận (VD: 0909000002)',
                          hintStyle: TextStyle(fontSize: 12, color: AppTheme.textMuted),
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

              if (recentRecipients.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Người nhận gần đây',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: recentRecipients.map((recent) {
                      final isPicked =
                          _accountController.text.replaceAll(' ', '').trim() == recent.phone;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Semantics(
                          button: true,
                          selected: isPicked,
                          label: 'Chọn người nhận ${recent.fullName} ${recent.phoneMasked}',
                          child: InkWell(
                            onTap: () => _selectRecentRecipient(recent),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: isPicked ? AppTheme.bgAccent.withValues(alpha: 0.35) : AppTheme.surface1,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isPicked ? AppTheme.fillAccent : AppTheme.borderStrong,
                                  width: isPicked ? 1.2 : 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.bgAccent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        recent.initials,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        recent.fullName,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        recent.phoneMasked,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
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

              // STEP 2: Chọn nguồn tiền (Ví chính hoặc Ví trả sau BNPL)
              const MockupSectionTitle(title: '2. Nguồn tiền thanh toán'),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: MockupCard(
                      isSelected: _fundingSource == 'MAIN_WALLET',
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
                      isSelected: _fundingSource == 'BNPL',
                      onTap: () {
                        if (isBnplUsable) {
                          setState(() => _fundingSource = 'BNPL');
                        } else if (bnplProfile == null) {
                          Navigator.pushNamed(context, '/bnpl/register');
                        } else {
                          AppFeedback.showError(
                            context,
                            'Ví trả sau đang bị tạm khóa do quá hạn',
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
                              fontSize: 13.5,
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
                              fontSize: 12,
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
              ),

              const SizedBox(height: 10),

              // STEP 3: Nhập số tiền & lời nhắn (chỉ mở khóa khi _isAccountVerified == true)
              MockupSectionTitle(
                title: '3. Số tiền & nội dung',
                trailing: availableBalance != null
                    ? Text(
                        '${_fundingSource == 'BNPL' ? 'Hạn mức BNPL' : 'Khả dụng'}: ${_formatCurrency(availableBalance)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      )
                    : null,
              ),

              if (!_isAccountVerified)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surface1,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border, width: 0.5),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 15, color: AppTheme.textMuted),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Nhập đúng SĐT ví người nhận để mở khóa nhập số tiền',
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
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
                      CurrencyInputField(
                        controller: _amountController,
                        enabled: _isAccountVerified,
                        hasError: isOverBalance || isOverSingleLimit,
                        hintText: 'Nhập số tiền chuyển',
                        fontSize: 15,
                        onChanged: (_) => setState(() {}),
                      ),

                      if (isOverBalance) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Số tiền vượt quá số dư khả dụng',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                        ),
                      ] else if (isOverSingleLimit) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Tối đa 20.000.000đ mỗi lần giao dịch',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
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
                                  _amountController.text = formatVndAmount(amt);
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
                                style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  hintText: 'Nhập nội dung chuyển tiền',
                                  hintStyle: TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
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
                        'Miễn phí giao dịch · Tối đa 20.000.000đ mỗi lần',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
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
