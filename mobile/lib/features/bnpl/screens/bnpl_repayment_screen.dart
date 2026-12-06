import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_formatter.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../../../repositories/challenge_repository.dart';
import '../../../widgets/currency_input_field.dart';
import '../../../widgets/mockup_widgets.dart';
import '../../../widgets/pin_verification_dialog.dart';
import '../models/bnpl_quote_model.dart';
import '../providers/bnpl_provider.dart';

class BnplRepaymentScreen extends ConsumerStatefulWidget {
  final String initialMethod; // 'DUE', 'FULL', 'PARTIAL'

  const BnplRepaymentScreen({
    super.key,
    this.initialMethod = 'DUE',
  });

  @override
  ConsumerState<BnplRepaymentScreen> createState() => _BnplRepaymentScreenState();
}

class _BnplRepaymentScreenState extends ConsumerState<BnplRepaymentScreen> {
  final _amountController = TextEditingController();
  final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');

  BnplQuoteModel? _quote;
  bool _isLoadingQuote = false;
  bool _isSubmitting = false;
  String? _quoteError;

  @override
  void initState() {
    super.initState();
    if (widget.initialMethod != 'PARTIAL') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadQuote();
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedPartialAmount {
    final clean = _amountController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('đ', '')
        .trim();
    return int.tryParse(clean) ?? 0;
  }

  String _extractError(Object? err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] is Map && data['error']['message'] != null) {
        return data['error']['message'].toString();
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return err?.toString().replaceAll('Exception:', '').trim() ?? 'Đã xảy ra lỗi';
  }

  String _serviceLabel(String? code) {
    switch (code) {
      case 'INTERNAL_TRANSFER':
        return 'Chuyển tiền ví nội bộ';
      case 'EVN_ELECTRICITY':
        return 'Thanh toán tiền điện EVN';
      case 'PHONE_TOPUP':
        return 'Nạp thẻ điện thoại';
      case 'WATER_BILL':
        return 'Thanh toán tiền nước';
      case 'INTERNET_BILL':
        return 'Thanh toán cước Internet';
      default:
        return code ?? 'Khoản nợ BNPL';
    }
  }

  String get _methodTitle {
    switch (widget.initialMethod) {
      case 'FULL':
        return 'Tất toán toàn bộ';
      case 'PARTIAL':
        return 'Trả một phần';
      case 'DUE':
      default:
        return 'Trả khoản đến hạn';
    }
  }

  Future<void> _loadQuote() async {
    int? partialAmt;
    if (widget.initialMethod == 'PARTIAL') {
      partialAmt = _parsedPartialAmount;
      if (partialAmt < 50000) {
        setState(() => _quoteError = 'Số tiền trả một phần tối thiểu là 50.000đ');
        return;
      }
    }

    setState(() {
      _isLoadingQuote = true;
      _quoteError = null;
    });

    final quote = await ref.read(bnplActionProvider.notifier).createQuote(
          method: widget.initialMethod,
          amount: partialAmt,
        );

    if (!mounted) return;
    if (quote != null) {
      setState(() {
        _quote = quote;
        _isLoadingQuote = false;
      });
    } else {
      final err = ref.read(bnplActionProvider).error;
      setState(() {
        _quote = null;
        _isLoadingQuote = false;
        _quoteError = _extractError(err);
      });
    }
  }

  Future<void> _handleConfirmRepayment() async {
    final quote = _quote;
    if (quote == null || _isSubmitting) return;

    final wallet = ref.read(walletProvider).wallet;
    if (wallet != null && quote.actualAmount > wallet.availableBalance) {
      AppFeedback.showError(
        context,
        'Số dư Ví chính không đủ để thanh toán khoản nợ này',
      );
      return;
    }

    final userId = ref.read(authStateProvider).user?.id ?? '';
    setState(() => _isSubmitting = true);

    try {
      final challengeRepo = ref.read(challengeRepositoryProvider);
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'BNPL_REPAYMENT',
        subjectId: userId,
        purpose: 'BNPL_REPAYMENT',
        allowedMethods: 'PIN',
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      String? verifiedAuthToken;
      final pinOk = await PinVerificationDialog.show(
        context,
        title: 'Xác thực trả nợ BNPL',
        subtitle:
            'Nhập mã PIN để thanh toán ${AppFormatter.vnd(quote.actualAmount)} từ Ví chính',
        onConfirm: (pin) async {
          final res = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
          );
          if (res.status != 'VERIFIED' || res.authToken == null || res.authToken!.isEmpty) {
            throw Exception('Xác thực PIN thất bại. Vui lòng thử lại.');
          }
          verifiedAuthToken = res.authToken;
        },
      );

      if (pinOk != true || verifiedAuthToken == null || !mounted) return;

      setState(() => _isSubmitting = true);
      final repayment = await ref.read(bnplActionProvider.notifier).executeRepayment(
            quoteId: quote.quoteId,
            authToken: verifiedAuthToken,
            idempotencyKey: 'repay-${quote.quoteId}',
          );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (repayment != null) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.textSuccess, size: 22),
                SizedBox(width: 8),
                Text('Trả nợ thành công', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                mockupKeyValue(
                  'Số tiền đã trả',
                  AppFormatter.vnd(repayment.amount),
                  isEmphasized: true,
                ),
                const SizedBox(height: 8),
                mockupKeyValue(
                  'Hạn mức khả dụng mới',
                  AppFormatter.vnd(repayment.restoredAvailableLimit),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('Hoàn tất'),
              ),
            ],
          ),
        );
      } else {
        final err = ref.read(bnplActionProvider).error;
        AppFeedback.showError(context, _extractError(err));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      AppFeedback.showError(context, _extractError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider).wallet;
    final availableWallet = wallet?.availableBalance ?? 0;
    final quote = _quote;
    final isInsufficientWallet = quote != null && quote.actualAmount > availableWallet;

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: _methodTitle,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.initialMethod == 'PARTIAL') ...[
                const MockupSectionTitle(title: 'Nhập số tiền muốn trả'),
                const SizedBox(height: 4),
                CurrencyInputField(
                  controller: _amountController,
                  hintText: 'Tối thiểu 50.000',
                ),
                const SizedBox(height: 8),
                MockupSecondaryButton(
                  label: 'Tạo báo giá trả nợ',
                  onPressed: _isLoadingQuote ? null : _loadQuote,
                ),
                const SizedBox(height: 12),
              ],

              if (_isLoadingQuote)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (_quoteError != null)
                MockupCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        _quoteError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textDanger),
                      ),
                      const SizedBox(height: 10),
                      MockupSecondaryButton(
                        label: 'Tải lại báo giá',
                        onPressed: _loadQuote,
                      ),
                    ],
                  ),
                )
              else if (quote != null) ...[
                // Quote Summary Card
                const MockupSectionTitle(title: 'Thông tin báo giá'),
                MockupCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      mockupKeyValue('Hình thức', _methodTitle),
                      const SizedBox(height: 6),
                      mockupKeyValue(
                        'Số tiền thanh toán',
                        AppFormatter.vnd(quote.actualAmount),
                        isEmphasized: true,
                      ),
                      const SizedBox(height: 8),
                      mockupKeyValue(
                        'Hiệu lực báo giá',
                        DateFormat('HH:mm dd/MM').format(quote.expiresAt.toLocal()),
                      ),
                    ],
                  ),
                ),

                if (quote.allocations.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const MockupSectionTitle(title: 'Phân bổ thanh toán'),
                  MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: List.generate(quote.allocations.length, (idx) {
                        final alloc = quote.allocations[idx];
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: idx == quote.allocations.length - 1 ? 0 : 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _serviceLabel(alloc.serviceCode),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Hạn: ${_dateFormatter.format(alloc.dueDate)} · Gốc ${AppFormatter.vnd(alloc.principalPaid)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                AppFormatter.vnd(alloc.totalPaid),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textAccent,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Thứ tự khấu trừ tự động: phí trễ hạn trước, sau đó gốc của khoản nợ đến hạn sớm nhất.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],

                const SizedBox(height: 10),

                // Funding source: Main Wallet only
                const MockupSectionTitle(title: 'Nguồn tiền thanh toán'),
                MockupCard(
                  isSelected: true,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ví chính',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Khả dụng: ${AppFormatter.vnd(availableWallet)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: isInsufficientWallet ? AppTheme.textDanger : AppTheme.textSuccess,
                        ),
                      ),
                    ],
                  ),
                ),

                if (isInsufficientWallet) ...[
                  const SizedBox(height: 8),
                  mockupWarningBanner(
                    'Số dư Ví chính không đủ. Vui lòng nạp thêm tiền vào ví trước khi trả nợ.',
                  ),
                ],

                const SizedBox(height: 18),

                MockupPrimaryButton(
                  label: 'Xác nhận trả nợ',
                  isLoading: _isSubmitting,
                  onPressed: (_isSubmitting || isInsufficientWallet)
                      ? null
                      : _handleConfirmRepayment,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
