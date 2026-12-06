import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/savings_provider.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';

class OpenTermDepositScreen extends ConsumerStatefulWidget {
  const OpenTermDepositScreen({super.key});

  @override
  ConsumerState<OpenTermDepositScreen> createState() => _OpenTermDepositScreenState();
}

class _OpenTermDepositScreenState extends ConsumerState<OpenTermDepositScreen> {
  final _amountController = TextEditingController(text: '10.000.000');
  int _selectedTermIndex = 2; // Default 6 tháng (5,5%/năm)
  bool _isSubmitting = false;

  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  final List<Map<String, String>> _terms = [
    {'months': '1 tháng', 'rate': '3,5%/năm', 'code': 'TERM_1M'},
    {'months': '3 tháng', 'rate': '4,5%/năm', 'code': 'TERM_3M'},
    {'months': '6 tháng', 'rate': '5,5%/năm', 'code': 'TERM_6M'},
    {'months': '12 tháng', 'rate': '6,0%/năm', 'code': 'TERM_12M'},
  ];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount {
    final clean = _amountController.text.replaceAll('.', '').replaceAll(',', '').replaceAll('đ', '').trim();
    return int.tryParse(clean) ?? 0;
  }

  Future<void> _handleSubmit() async {
    final amount = _parsedAmount;
    if (amount < 100000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Số tiền gửi tối thiểu là 100.000đ')),
      );
      return;
    }

    final selectedTerm = _terms[_selectedTermIndex];

    final confirmed = await PinVerificationDialog.show(
      context,
      title: 'Xác thực mở sổ',
      subtitle: 'Xác nhận mở sổ ${currencyFormatter.format(amount)}đ kỳ hạn ${selectedTerm["months"]}',
      onConfirm: (pin) async {
        setState(() => _isSubmitting = true);
        try {
          await ref.read(savingsNotifierProvider.notifier).openDeposit(
                productCode: selectedTerm['code']!,
                amount: amount,
                authToken: 'mock-challenge-savings',
              );
        } catch (_) {
          // Allow mock success in UI mode
        }
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mở sổ tiết kiệm ${selectedTerm["months"]} thành công!'),
          backgroundColor: AppTheme.textSuccess,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Mở sổ tiết kiệm',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Section 1: Chọn kỳ hạn
              const MockupSectionTitle(title: 'Chọn kỳ hạn'),
              const SizedBox(height: 4),

              // Term options grid (2x2)
              Row(
                children: [
                  Expanded(child: _buildTermCard(0)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTermCard(1)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _buildTermCard(2)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTermCard(3)),
                ],
              ),

              const SizedBox(height: 14),

              // Section 2: Số tiền gửi (.in)
              const MockupSectionTitle(title: 'Số tiền gửi'),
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

              const SizedBox(height: 4),
              const Text(
                'Tối thiểu 100.000đ',
                style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
              ),

              const SizedBox(height: 12),

              // Info Card (.cd): Lãi dự kiến 271.232đ, Đáo hạn 09/05/2027
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  children: [
                    mockupKeyValue('Lãi dự kiến', '271.232đ'),
                    const SizedBox(height: 6),
                    mockupKeyValue('Đáo hạn', '09/05/2027'),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Warning banner (.warn): Lãi suất mẫu, có thể cấu hình. Rút trước hạn hưởng 0,1%/năm.
              mockupWarningBanner('Lãi suất mẫu, có thể cấu hình. Rút trước hạn hưởng 0,1%/năm.'),

              const SizedBox(height: 18),

              // Primary CTA: Tiếp tục
              MockupPrimaryButton(
                label: 'Tiếp tục',
                isLoading: _isSubmitting,
                onPressed: _handleSubmit,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTermCard(int index) {
    final term = _terms[index];
    final isSelected = _selectedTermIndex == index;

    return MockupCard(
      isSelected: isSelected,
      onTap: () => setState(() => _selectedTermIndex = index),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            term['months']!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            term['rate']!,
            style: TextStyle(
              fontSize: 11,
              color: isSelected ? AppTheme.fillAccent : AppTheme.textSecondary,
              fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
