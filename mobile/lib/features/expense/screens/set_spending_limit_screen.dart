import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../widgets/mockup_widgets.dart';
import '../models/spending_limit.dart';
import '../providers/expense_provider.dart';
import '../repositories/expense_repository.dart';

class SetSpendingLimitScreen extends ConsumerStatefulWidget {
  final SpendingLimitModel? existingLimit;

  const SetSpendingLimitScreen({super.key, this.existingLimit});

  @override
  ConsumerState<SetSpendingLimitScreen> createState() => _SetSpendingLimitScreenState();
}

class _SetSpendingLimitScreenState extends ConsumerState<SetSpendingLimitScreen> {
  final _amountController = TextEditingController();
  String _selectedPeriodType = 'MONTH'; // WEEK, MONTH, CUSTOM
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));

  bool _isLoading = false;
  SpendingLimitPreviewModel? _preview;
  String? _errorMessage;

  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  @override
  void initState() {
    super.initState();
    if (widget.existingLimit != null) {
      final l = widget.existingLimit!;
      _amountController.text = l.amount.toString();
      _selectedPeriodType = l.periodType;
      _startDate = DateTime.tryParse(l.startDate) ?? DateTime.now();
      _endDate = DateTime.tryParse(l.endDate) ?? DateTime.now().add(const Duration(days: 30));
    }
    _amountController.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    if (_amountController.text.isNotEmpty) {
      _fetchPreview();
    } else {
      setState(() {
        _preview = null;
      });
    }
  }

  Future<void> _fetchPreview() async {
    final amount = int.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', ''));
    if (amount == null || amount <= 0) return;

    try {
      final repo = ref.read(expenseRepositoryProvider);
      final preview = await repo.previewLimit(
        amount: amount,
        periodType: _selectedPeriodType,
        startDate: _selectedPeriodType == 'CUSTOM' ? DateFormat('yyyy-MM-dd').format(_startDate) : null,
        endDate: _selectedPeriodType == 'CUSTOM' ? DateFormat('yyyy-MM-dd').format(_endDate) : null,
      );
      if (mounted) {
        setState(() {
          _preview = preview;
          _errorMessage = null;
        });
      }
    } catch (_) {
      // preview error can be silent
    }
  }

  Future<void> _submit({bool acknowledgeBelowSpent = false}) async {
    final amount = int.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      AppFeedback.showError(context, 'Vui lòng nhập số tiền hạn mức hợp lệ (> 0)');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final notifier = ref.read(spendingLimitsProvider.notifier);
      if (widget.existingLimit != null) {
        await notifier.updateLimit(
          widget.existingLimit!.id,
          amount: amount,
          endDate: _selectedPeriodType == 'CUSTOM' ? DateFormat('yyyy-MM-dd').format(_endDate) : null,
          acknowledgeBelowSpent: acknowledgeBelowSpent,
        );
      } else {
        await notifier.createLimit(
          amount: amount,
          periodType: _selectedPeriodType,
          startDate: _selectedPeriodType == 'CUSTOM' ? DateFormat('yyyy-MM-dd').format(_startDate) : null,
          endDate: _selectedPeriodType == 'CUSTOM' ? DateFormat('yyyy-MM-dd').format(_endDate) : null,
          acknowledgeBelowSpent: acknowledgeBelowSpent,
        );
      }

      if (mounted) {
        AppFeedback.showSuccess(
          context,
          widget.existingLimit != null
              ? 'Cập nhật hạn mức thành công!'
              : 'Thiết lập hạn mức thành công!',
        );
        Navigator.of(context).pop();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        // LIMIT_BELOW_SPENT
        final data = e.response?.data;
        final spentInPeriod = data?['error']?['details']?['spentInPeriod'] ?? _preview?.spentInPeriod ?? 0;

        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Hạn mức nhỏ hơn số đã chi'),
            content: Text(
              'Số tiền đã chi tiêu trong kỳ này là ${currencyFormatter.format(spentInPeriod)}, lớn hơn hạn mức mới bạn vừa nhập (${currencyFormatter.format(amount)}).\n\nBạn có chắc chắn muốn áp dụng hạn mức này không?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Xác nhận'),
              ),
            ],
          ),
        );

        if (confirmed == true) {
          await _submit(acknowledgeBelowSpent: true);
        }
      } else {
        setState(() {
          _errorMessage = e.response?.data?['error']?['message'] ?? 'Đã có lỗi xảy ra';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: widget.existingLimit != null ? 'Chỉnh sửa hạn mức' : 'Thiết lập hạn mức',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period Type Selector
            const Text(
              'Kỳ hạn mức',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'WEEK', label: Text('Tuần')),
                ButtonSegment(value: 'MONTH', label: Text('Tháng')),
                ButtonSegment(value: 'CUSTOM', label: Text('Tùy chỉnh')),
              ],
              selected: {_selectedPeriodType},
              onSelectionChanged: (val) {
                setState(() {
                  _selectedPeriodType = val.first;
                });
                _fetchPreview();
              },
            ),
            const SizedBox(height: 20),

            // Custom Date Range
            if (_selectedPeriodType == 'CUSTOM') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(DateFormat('dd/MM/yyyy').format(_startDate)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => _startDate = picked);
                          _fetchPreview();
                        }
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('đến'),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(DateFormat('dd/MM/yyyy').format(_endDate)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _endDate,
                          firstDate: _startDate,
                          lastDate: _startDate.add(const Duration(days: 366)),
                        );
                        if (picked != null) {
                          setState(() => _endDate = picked);
                          _fetchPreview();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Amount Input
            const Text(
              'Số tiền hạn mức (VND)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Ví dụ: 5.000.000',
                suffixText: 'đ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            // Preview Box
            if (_preview != null) ...[
              Card(
                color: Colors.blue.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dự tính tình trạng hạn mức',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Đã chi trong kỳ:'),
                          Text(
                            currencyFormatter.format(_preview!.spentInPeriod),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Khả dụng còn lại:'),
                          Text(
                            currencyFormatter.format(_preview!.remainingAmount),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _preview!.remainingAmount > 0 ? Colors.green.shade700 : Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_preview!.percentage / 100.0).clamp(0.0, 1.0),
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _preview!.isExceeded
                                ? Colors.red
                                : (_preview!.isWarning ? Colors.orange : Colors.blue),
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isLoading ? null : () => _submit(acknowledgeBelowSpent: false),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.existingLimit != null ? 'Lưu thay đổi' : 'Xác nhận tạo hạn mức'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
