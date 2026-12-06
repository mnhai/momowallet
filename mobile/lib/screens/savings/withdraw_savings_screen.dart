import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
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

  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  @override
  void initState() {
    super.initState();
    final initialAmt = math.min(4000000, widget.currentAmount);
    _amountController = TextEditingController(
      text: initialAmt > 0 ? initialAmt.toString() : '0',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount {
    final clean = _amountController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('đ', '')
        .trim();
    return int.tryParse(clean) ?? 0;
  }

  void _onModeChanged(int index) {
    setState(() {
      _selectedModeIndex = index;
      if (index == 1) {
        _amountController.text = widget.currentAmount.toString();
      } else {
        _amountController.text = math.min(4000000, widget.currentAmount).toString();
      }
    });
  }

  Future<void> _handleWithdraw() async {
    final amount = _parsedAmount;
    if (amount <= 0 || amount > widget.currentAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số tiền rút hợp lệ (không vượt quá số dư gửi)'),
          backgroundColor: AppTheme.textDanger,
        ),
      );
      return;
    }

    final confirmed = await PinVerificationDialog.show(
      context,
      title: 'Xác thực rút tiết kiệm',
      subtitle: 'Xác nhận rút ${currencyFormatter.format(amount)}đ về Ví chính',
      onConfirm: (pin) async {
        setState(() => _isSubmitting = true);
        await Future.delayed(const Duration(milliseconds: 500));
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rút ${currencyFormatter.format(amount)}đ về Ví chính thành công!'),
          backgroundColor: AppTheme.textSuccess,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final withdrawAmount = _parsedAmount;
    final remainingAmount = (widget.currentAmount - withdrawAmount).clamp(0, widget.currentAmount);
    final interestGain = (withdrawAmount * widget.earlyWithdrawRate * widget.depositDays / 365).floor();
    final totalPayout = withdrawAmount + interestGain;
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
        rightAction: const MockupDotsAction(),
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
                    const Text('Khoản gửi', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      widget.depositTitle,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Đã gửi ${widget.depositDays} ngày',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Warning banner (.warn)
              mockupWarningBanner('Rút trước hạn: phần rút chỉ hưởng lãi $earlyRateStr.'),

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

              // Field: số tiền rút (.in)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surface2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        readOnly: _selectedModeIndex == 1,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: '0',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const Text('đ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Info Card (.cd): Lãi nhận, Tổng nhận, Còn gửi
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    mockupKeyValue('Lãi nhận', '${currencyFormatter.format(interestGain)}đ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('Tổng nhận', '${currencyFormatter.format(totalPayout)}đ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('Còn gửi', '${currencyFormatter.format(remainingAmount)}đ'),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Note text (.mu)
              Text(
                'Phần còn lại giữ lãi $annualRateStr$maturityText.',
                style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
              ),

              const SizedBox(height: 18),

              // Primary CTA: Xác nhận rút (.bt)
              MockupPrimaryButton(
                label: 'Xác nhận rút',
                isLoading: _isSubmitting,
                onPressed: _handleWithdraw,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
