import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../models/term_deposit.dart';
import '../../providers/auth_provider.dart';
import '../../providers/savings_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/currency_input_field.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';

class WithdrawSavingsScreen extends ConsumerStatefulWidget {
  final String? depositId;
  final String depositTitle;
  final int depositDays;
  final int currentAmount;
  final double annualRate;
  final double earlyWithdrawRate;
  final String maturityDate;

  const WithdrawSavingsScreen({
    super.key,
    this.depositId,
    this.depositTitle = '10.000.000đ · 6 tháng',
    this.depositDays = 0,
    this.currentAmount = 10000000,
    this.annualRate = 0.05,
    this.earlyWithdrawRate = 0.001,
    this.maturityDate = '',
  });

  @override
  ConsumerState<WithdrawSavingsScreen> createState() => _WithdrawSavingsScreenState();
}

class _WithdrawSavingsScreenState extends ConsumerState<WithdrawSavingsScreen> {
  late final TextEditingController _amountController;
  int _selectedModeIndex = 0; // 0: Rút một phần, 1: Rút toàn bộ
  bool _isSubmitting = false;

  Timer? _previewDebounce;
  TermDepositSettlePreviewModel? _preview;
  bool _isLoadingPreview = false;
  String? _previewError;

  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  @override
  void initState() {
    super.initState();
    final initialAmt = math.min(4000000, widget.currentAmount);
    _amountController = TextEditingController(
      text: initialAmt > 0 ? formatVndAmount(initialAmt) : '0',
    );
    if (widget.depositId != null && widget.depositId!.isNotEmpty && initialAmt > 0) {
      Future.microtask(() => _fetchPreview());
    }
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount => parseVndAmount(_amountController.text);

  String _extractError(Object err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] is Map && data['error']['message'] != null) {
        return data['error']['message'].toString();
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return err.toString().replaceAll('Exception:', '').trim();
  }

  void _schedulePreview() {
    _previewDebounce?.cancel();
    if (widget.depositId == null || widget.depositId!.isEmpty) return;

    final amount = _parsedAmount;
    if (amount <= 0 || amount > widget.currentAmount) {
      setState(() {
        _preview = null;
        _previewError = null;
        _isLoadingPreview = false;
      });
      return;
    }

    _previewDebounce = Timer(const Duration(milliseconds: 250), () {
      _fetchPreview();
    });
  }

  Future<void> _fetchPreview() async {
    if (widget.depositId == null || widget.depositId!.isEmpty) return;
    final amount = _parsedAmount;
    if (amount <= 0 || amount > widget.currentAmount) return;

    setState(() {
      _isLoadingPreview = true;
      _previewError = null;
    });

    try {
      final preview = await ref.read(savingsNotifierProvider.notifier).previewSettle(
            widget.depositId!,
            amount: _selectedModeIndex == 1 ? null : amount,
          );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _isLoadingPreview = false;
        _previewError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _preview = null;
        _isLoadingPreview = false;
        _previewError = _extractError(e);
      });
    }
  }

  void _onModeChanged(int index) {
    setState(() {
      _selectedModeIndex = index;
      if (index == 1) {
        _amountController.text = formatVndAmount(widget.currentAmount);
      } else {
        _amountController.text = formatVndAmount(math.min(4000000, widget.currentAmount));
      }
    });
    _schedulePreview();
  }

  Future<void> _handleWithdraw() async {
    final depositId = widget.depositId;
    if (depositId == null || depositId.isEmpty) {
      AppFeedback.showError(context, 'Không xác định được sổ tiết kiệm cần rút');
      return;
    }

    final amount = _parsedAmount;
    if (amount <= 0 || amount > widget.currentAmount) {
      AppFeedback.showError(
        context,
        'Vui lòng nhập số tiền rút hợp lệ (không vượt quá số dư gửi)',
      );
      return;
    }

    final userId = ref.read(authStateProvider).user?.id ?? '';
    setState(() => _isSubmitting = true);

    try {
      // Đảm bảo có preview mới nhất trước khi mở PIN
      final preview = _preview ??
          await ref.read(savingsNotifierProvider.notifier).previewSettle(
                depositId,
                amount: _selectedModeIndex == 1 ? null : amount,
              );

      final challengeRepo = ref.read(challengeRepositoryProvider);
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'TERM_DEPOSIT_SETTLE',
        subjectId: userId,
        purpose: 'TERM_DEPOSIT_SETTLE',
        allowedMethods: 'PIN',
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      TermDepositSettleModel? settleResult;
      final confirmed = await PinVerificationDialog.show(
        context,
        title: 'Xác thực rút tiết kiệm',
        subtitle: 'Xác nhận nhận ${currencyFormatter.format(preview.payout)}đ về Ví chính',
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

          settleResult = await ref.read(savingsNotifierProvider.notifier).settleDeposit(
                depositId,
                amount: _selectedModeIndex == 1 ? null : amount,
                authToken: authToken,
              );
        },
      );

      if (confirmed == true && settleResult != null && mounted) {
        await Future.wait([
          ref.read(walletProvider.notifier).fetchWallet(),
          ref.read(transactionsProvider.notifier).fetchTransactions(),
        ]);
        if (!mounted) return;
        AppFeedback.showSuccess(
          context,
          'Rút ${currencyFormatter.format(settleResult!.totalPayout)}đ về Ví chính thành công!',
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      AppFeedback.showError(context, _extractError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final withdrawAmount = _parsedAmount;
    final isAmountValid = withdrawAmount > 0 && withdrawAmount <= widget.currentAmount;
    final remainingAmount =
        _preview?.remainingAfter ?? (widget.currentAmount - withdrawAmount).clamp(0, widget.currentAmount);
    final interestGain = _preview?.interest ??
        (withdrawAmount * widget.earlyWithdrawRate * widget.depositDays / 365).floor();
    final totalPayout = _preview?.payout ?? (withdrawAmount + interestGain);

    final earlyRateStr = '${(widget.earlyWithdrawRate * 100).toStringAsFixed(1)}%/năm';
    final annualRateStr = '${(widget.annualRate * 100).toStringAsFixed(1)}%/năm';
    final maturityText = widget.maturityDate.isNotEmpty
        ? ' và ngày đáo hạn ${widget.maturityDate}'
        : ' và ngày đáo hạn cũ';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Rút tiết kiệm',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card: Khoản gửi (.cd)
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Khoản gửi', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 3),
                    Text(
                      widget.depositTitle,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Đã gửi ${widget.depositDays} ngày',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Warning banner (.warn)
              mockupWarningBanner(_preview?.warning ?? 'Rút trước hạn: phần rút chỉ hưởng lãi $earlyRateStr.'),

              const SizedBox(height: 12),

              // Segmented chips: Rút một phần · Rút toàn bộ
              Row(
                children: [
                  MockupChip(
                    label: 'Rút một phần',
                    isSelected: _selectedModeIndex == 0,
                    onTap: () => _onModeChanged(0),
                  ),
                  const SizedBox(width: 8),
                  MockupChip(
                    label: 'Rút toàn bộ',
                    isSelected: _selectedModeIndex == 1,
                    onTap: () => _onModeChanged(1),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Single-border formatted currency input
              CurrencyInputField(
                controller: _amountController,
                readOnly: _selectedModeIndex == 1,
                hasError: withdrawAmount > widget.currentAmount || _previewError != null,
                onChanged: (_) {
                  setState(() {});
                  _schedulePreview();
                },
              ),

              if (withdrawAmount > widget.currentAmount) ...[
                const SizedBox(height: 6),
                const Text(
                  'Số tiền rút vượt quá gốc còn lại',
                  style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                ),
              ] else if (_previewError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _previewError!,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textDanger),
                ),
              ],

              const SizedBox(height: 12),

              // Info Card (.cd): Lãi nhận, Tổng nhận, Còn gửi
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    mockupKeyValue(
                      'Lãi nhận',
                      _isLoadingPreview ? 'Đang tính...' : '${currencyFormatter.format(interestGain)}đ',
                    ),
                    const SizedBox(height: 6),
                    mockupKeyValue(
                      'Tổng nhận',
                      _isLoadingPreview ? 'Đang tính...' : '${currencyFormatter.format(totalPayout)}đ',
                      isEmphasized: true,
                    ),
                    const SizedBox(height: 6),
                    mockupKeyValue('Còn gửi', '${currencyFormatter.format(remainingAmount)}đ'),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Note text (.mu)
              Text(
                'Phần còn lại giữ lãi $annualRateStr$maturityText.',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),

              const SizedBox(height: 18),

              // Primary CTA: Xác nhận rút (.bt)
              MockupPrimaryButton(
                label: 'Xác nhận rút',
                isLoading: _isSubmitting,
                onPressed: (isAmountValid && _previewError == null && !_isSubmitting)
                    ? _handleWithdraw
                    : null,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
