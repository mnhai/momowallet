import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/payment_service_model.dart';
import '../providers/bnpl_provider.dart';

class BnplPayServiceScreen extends ConsumerStatefulWidget {
  final PaymentServiceModel service;

  const BnplPayServiceScreen({super.key, required this.service});

  @override
  ConsumerState<BnplPayServiceScreen> createState() => _BnplPayServiceScreenState();
}

class _BnplPayServiceScreenState extends ConsumerState<BnplPayServiceScreen> {
  final _amountController = TextEditingController();
  final _customerCodeController = TextEditingController();
  bool _isLoading = false;

  final List<int> _suggestedAmounts = [50000, 100000, 200000, 500000];

  @override
  void dispose() {
    _amountController.dispose();
    _customerCodeController.dispose();
    super.dispose();
  }

  void _onPay() async {
    final amountText = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền thanh toán hợp lệ')),
      );
      return;
    }

    final profile = ref.read(bnplProfileProvider).value;
    if (profile != null && amount > profile.availableLimit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Số tiền thanh toán vượt quá hạn mức khả dụng của Ví trả sau')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final notifier = ref.read(bnplActionProvider.notifier);
    final res = await notifier.payService(
      serviceCode: widget.service.code,
      amount: amount,
      serviceDetails: {
        'customerCode': _customerCodeController.text.trim(),
      },
    );
    setState(() => _isLoading = false);

    if (res != null && mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Thanh toán thành công!'),
          content: Text(
            'Bạn đã thanh toán ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(amount)} cho dịch vụ ${widget.service.name} bằng Ví Trả Sau.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } else if (mounted) {
      final state = ref.read(bnplActionProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error?.toString() ?? 'Thanh toán thất bại. Vui lòng kiểm tra lại.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(bnplProfileProvider);
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.service.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Available limit banner
            profileAsync.when(
              data: (profile) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Hạn mức khả dụng:', style: TextStyle(color: Colors.black87)),
                    Text(
                      currencyFormat.format(profile.availableLimit),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                    ),
                  ],
                ),
              ),
              loading: () => const SizedBox(),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _customerCodeController,
              decoration: InputDecoration(
                labelText: widget.service.code.contains('PHONE') ? 'Số điện thoại nhận tiền' : 'Mã khách hàng / Mã hóa đơn',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số tiền thanh toán',
                border: OutlineInputBorder(),
                suffixText: 'VND',
                prefixIcon: Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: _suggestedAmounts.map((amt) {
                return ActionChip(
                  label: Text(currencyFormat.format(amt)),
                  onPressed: () {
                    _amountController.text = amt.toString();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.credit_card, color: Colors.deepPurple),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nguồn thanh toán', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text('Ví Trả Sau (Miễn lãi đến 45 ngày)', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _onPay,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Xác Nhận Thanh Toán', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
