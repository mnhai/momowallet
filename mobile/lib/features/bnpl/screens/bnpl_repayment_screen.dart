import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/bnpl_quote_model.dart';
import '../providers/bnpl_provider.dart';

class BnplRepaymentScreen extends ConsumerStatefulWidget {
  const BnplRepaymentScreen({super.key});

  @override
  ConsumerState<BnplRepaymentScreen> createState() => _BnplRepaymentScreenState();
}

class _BnplRepaymentScreenState extends ConsumerState<BnplRepaymentScreen> {
  String _selectedMethod = 'FULL'; // DUE, FULL, PARTIAL
  final _amountController = TextEditingController();
  BnplQuoteModel? _currentQuote;
  bool _isLoadingQuote = false;
  bool _isExecuting = false;

  final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _getQuote() async {
    int? amount;
    if (_selectedMethod == 'PARTIAL') {
      final parsed = int.tryParse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), ''));
      if (parsed == null || parsed < 50000) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Số tiền thanh toán một phần tối thiểu là 50.000đ')),
        );
        return;
      }
      amount = parsed;
    }

    setState(() {
      _isLoadingQuote = true;
      _currentQuote = null;
    });

    final notifier = ref.read(bnplActionProvider.notifier);
    final quote = await notifier.createQuote(method: _selectedMethod, amount: amount);

    setState(() {
      _isLoadingQuote = false;
      _currentQuote = quote;
    });

    if (quote == null && mounted) {
      final state = ref.read(bnplActionProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error?.toString() ?? 'Không thể tạo báo giá trả nợ')),
      );
    }
  }

  void _onConfirmRepayment() async {
    if (_currentQuote == null) return;

    setState(() => _isExecuting = true);
    final notifier = ref.read(bnplActionProvider.notifier);
    final res = await notifier.executeRepayment(quoteId: _currentQuote!.quoteId);
    setState(() => _isExecuting = false);

    if (res != null && mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Thanh toán nợ thành công!'),
          content: Text(
            'Bạn đã thanh toán ${currencyFormat.format(res.amount)} từ Ví Chính. '
            'Hạn mức khả dụng Ví trả sau đã được khôi phục lên ${currencyFormat.format(res.restoredAvailableLimit)}.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text('Hoàn tất'),
            ),
          ],
        ),
      );
    } else if (mounted) {
      final state = ref.read(bnplActionProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error?.toString() ?? 'Thanh toán nợ thất bại. Vui lòng thử lại.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh Toán Ví Trả Sau'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Chọn phương thức thanh toán',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            _buildMethodSelector(),
            if (_selectedMethod == 'PARTIAL') ...[
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền muốn thanh toán',
                  border: OutlineInputBorder(),
                  suffixText: 'VND',
                  helperText: 'Tối thiểu 50.000 VND',
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoadingQuote ? null : _getQuote,
              icon: const Icon(Icons.calculate),
              label: Text(_isLoadingQuote ? 'Đang tính toán...' : 'Lấy Báo Giá & Xem Phân Bổ'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
              ),
            ),
            if (_currentQuote != null) ...[
              const SizedBox(height: 24),
              _buildQuotePreviewCard(_currentQuote!),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isExecuting ? null : _onConfirmRepayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: _isExecuting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Xác Nhận Thanh Toán (${currencyFormat.format(_currentQuote!.actualAmount)})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMethodSelector() {
    return Column(
      children: [
        RadioListTile<String>(
          title: const Text('Toàn bộ dư nợ (FULL)'),
          subtitle: const Text('Thanh toán toàn bộ gốc và phí phát sinh của tất cả khoản nợ'),
          value: 'FULL',
          groupValue: _selectedMethod,
          onChanged: (val) {
            setState(() {
              _selectedMethod = val!;
              _currentQuote = null;
            });
          },
        ),
        RadioListTile<String>(
          title: const Text('Đến hạn thanh toán (DUE)'),
          subtitle: const Text('Thanh toán các khoản nợ đã đến hạn hoặc quá hạn của kỳ này'),
          value: 'DUE',
          groupValue: _selectedMethod,
          onChanged: (val) {
            setState(() {
              _selectedMethod = val!;
              _currentQuote = null;
            });
          },
        ),
        RadioListTile<String>(
          title: const Text('Một phần dư nợ (PARTIAL)'),
          subtitle: const Text('Tự chọn số tiền thanh toán (Chỉ áp dụng khi không có nợ quá hạn)'),
          value: 'PARTIAL',
          groupValue: _selectedMethod,
          onChanged: (val) {
            setState(() {
              _selectedMethod = val!;
              _currentQuote = null;
            });
          },
        ),
      ],
    );
  }

  Widget _buildQuotePreviewCard(BnplQuoteModel quote) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Số tiền thanh toán:', style: TextStyle(fontSize: 15, color: Colors.grey)),
              Text(
                currencyFormat.format(quote.actualAmount),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
              ),
            ],
          ),
          const Divider(height: 24),
          const Text(
            'Thứ tự phân bổ Thác nước (BR-30 Waterfall):',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ...quote.allocations.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final alloc = entry.value;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.blue.shade100,
                    child: Text('$idx', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alloc.serviceCode ?? 'Dịch vụ',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'Hạn: ${dateFormat.format(alloc.dueDate)} | Gốc: ${currencyFormat.format(alloc.principalPaid)} | Phí: ${currencyFormat.format(alloc.feePaid)}',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    currencyFormat.format(alloc.totalPaid),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.amber),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Nguồn tiền trích từ Ví Chính. Báo giá có hiệu lực trong 15 phút.',
                    style: TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
