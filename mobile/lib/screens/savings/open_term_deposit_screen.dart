import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/savings_product.dart';
import '../../models/term_deposit.dart';
import '../../providers/savings_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/pin_verification_dialog.dart';

class OpenTermDepositScreen extends ConsumerStatefulWidget {
  const OpenTermDepositScreen({super.key});

  @override
  ConsumerState<OpenTermDepositScreen> createState() => _OpenTermDepositScreenState();
}

class _OpenTermDepositScreenState extends ConsumerState<OpenTermDepositScreen> {
  final _amountController = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  SavingsProductModel? _selectedProduct;
  TermDepositPreviewModel? _preview;
  Timer? _debounce;
  bool _isLoadingPreview = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amountController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onAmountChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetchPreview();
    });
  }

  Future<void> _fetchPreview() async {
    final clean = _amountController.text.replaceAll('.', '').replaceAll(',', '').trim();
    final amount = int.tryParse(clean) ?? 0;

    if (_selectedProduct == null || amount < 100000) {
      setState(() {
        _preview = null;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoadingPreview = true;
      _errorMessage = null;
    });

    try {
      final prev = await ref.read(savingsNotifierProvider.notifier).previewOpenDeposit(
            productCode: _selectedProduct!.code,
            amount: amount,
          );
      if (mounted) {
        setState(() {
          _preview = prev;
          _isLoadingPreview = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _preview = null;
          _isLoadingPreview = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  void _quickAdd(int addAmount) {
    final current = int.tryParse(_amountController.text.replaceAll('.', '')) ?? 0;
    _amountController.text = (current + addAmount).toString();
    _fetchPreview();
  }

  void _setAllBalance(int balance) {
    _amountController.text = balance.toString();
    _fetchPreview();
  }

  Future<void> _submitOpen() async {
    if (_selectedProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn gói tiết kiệm')),
      );
      return;
    }

    final clean = _amountController.text.replaceAll('.', '').replaceAll(',', '').trim();
    final amount = int.tryParse(clean) ?? 0;

    if (amount < _selectedProduct!.minAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Số tiền gửi tối thiểu là ${_currencyFormat.format(_selectedProduct!.minAmount)}')),
      );
      return;
    }

    // Require PIN confirmation
    final confirmed = await PinVerificationDialog.show(
      context,
      title: 'Xác thực mở sổ tiết kiệm',
      subtitle: 'Xác nhận mở sổ ${_currencyFormat.format(amount)} kỳ hạn ${_selectedProduct!.name}',
      onConfirm: (pin) async {
        await ref.read(savingsNotifierProvider.notifier).openDeposit(
              productCode: _selectedProduct!.code,
              amount: amount,
            );
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mở sổ tiết kiệm thành công!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(savingsProductsProvider);
    final walletState = ref.watch(walletProvider);
    final walletBalance = walletState.wallet?.availableBalance ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Mở sổ tiết kiệm')),
      body: productsAsync.when(
        data: (products) {
          if (_selectedProduct == null && products.isNotEmpty) {
            _selectedProduct = products.first;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Wallet balance banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Số dư ví khả dụng:'),
                      Text(
                        _currencyFormat.format(walletBalance),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Choose package
                const Text('Chọn kỳ hạn gửi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: products.map((prod) {
                    final isSelected = _selectedProduct?.code == prod.code;
                    return ChoiceChip(
                      label: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(prod.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                          Text(
                            prod.ratePercentString,
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white : AppTheme.successColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedProduct = prod;
                          });
                          _fetchPreview();
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Amount input
                const Text('Số tiền gửi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  onChanged: _onAmountChanged,
                  decoration: InputDecoration(
                    hintText: 'Tối thiểu 100.000đ',
                    suffixText: 'VND',
                    prefixIcon: const Icon(Icons.monetization_on_outlined),
                    errorText: _errorMessage,
                  ),
                ),
                const SizedBox(height: 8),

                // Quick chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ActionChip(label: const Text('+1.000.000đ'), onPressed: () => _quickAdd(1000000)),
                      const SizedBox(width: 6),
                      ActionChip(label: const Text('+5.000.000đ'), onPressed: () => _quickAdd(5000000)),
                      const SizedBox(width: 6),
                      ActionChip(label: const Text('+10.000.000đ'), onPressed: () => _quickAdd(10000000)),
                      const SizedBox(width: 6),
                      ActionChip(label: const Text('Toàn bộ số dư'), onPressed: () => _setAllBalance(walletBalance)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Live Preview Card
                if (_isLoadingPreview)
                  const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                else if (_preview != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: Colors.grey.shade200, blurRadius: 6, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Dự toán sinh lời', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Divider(height: 20),
                        _buildPreviewRow('Lãi suất áp dụng', '${(_preview!.annualRate * 100).toStringAsFixed(2)}%/năm', isHighlight: true),
                        _buildPreviewRow('Ngày mở sổ', _preview!.openDate),
                        _buildPreviewRow('Ngày đáo hạn', _preview!.maturityDate),
                        _buildPreviewRow('Tiền lãi dự tính', _currencyFormat.format(_preview!.expectedInterest), isHighlight: true),
                        const Divider(height: 20),
                        Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: Colors.amber.shade800),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nếu rút trước hạn, bạn chỉ hưởng lãi không kỳ hạn 0.1%/năm cho số ngày thực gửi.',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),

                // Submit button
                ElevatedButton(
                  onPressed: _submitOpen,
                  child: const Text('Xác nhận mở sổ'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }

  Widget _buildPreviewRow(String label, String value, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
              color: isHighlight ? AppTheme.successColor : Colors.black87,
              fontSize: isHighlight ? 15 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
