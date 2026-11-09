import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/group_fund_provider.dart';

class CreateGroupFundScreen extends ConsumerStatefulWidget {
  const CreateGroupFundScreen({super.key});

  @override
  ConsumerState<CreateGroupFundScreen> createState() => _CreateGroupFundScreenState();
}

class _CreateGroupFundScreenState extends ConsumerState<CreateGroupFundScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _goalDescController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _ruleController = TextEditingController();
  final _minContributionController = TextEditingController();
  final _maxWithdrawController = TextEditingController();

  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _goalDescController.dispose();
    _targetAmountController.dispose();
    _ruleController.dispose();
    _minContributionController.dispose();
    _maxWithdrawController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final targetAmount = int.tryParse(_targetAmountController.text.trim().replaceAll(RegExp(r'[^0-9]'), ''));
    final minContrib = int.tryParse(_minContributionController.text.trim().replaceAll(RegExp(r'[^0-9]'), ''));
    final maxWithdraw = int.tryParse(_maxWithdrawController.text.trim().replaceAll(RegExp(r'[^0-9]'), ''));

    setState(() => _isLoading = true);

    try {
      final res = await ref.read(groupFundActionNotifierProvider.notifier).createFund(
            name: _nameController.text.trim(),
            description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
            goalDescription: _goalDescController.text.trim().isEmpty ? null : _goalDescController.text.trim(),
            targetAmount: targetAmount,
            contributionRuleText: _ruleController.text.trim().isEmpty ? null : _ruleController.text.trim(),
            minContribution: minContrib,
            maxWithdrawPerTxn: maxWithdraw,
          );

      if (mounted) {
        Navigator.pop(context, res);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tạo quỹ nhóm thành công!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tạo quỹ thất bại: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tạo quỹ nhóm mới'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Tên quỹ nhóm *',
                  hintText: 'Ví dụ: Quỹ Đi Du Lịch Hè 2026',
                  prefixIcon: Icon(Icons.groups_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Vui lòng nhập tên quỹ nhóm';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Mô tả ngắn gọn',
                  hintText: 'Mục đích lập quỹ, đối tượng tham gia...',
                  prefixIcon: Icon(Icons.description_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetAmountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền mục tiêu (VND, tùy chọn)',
                  hintText: 'Ví dụ: 10000000',
                  prefixIcon: Icon(Icons.flag_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _goalDescController,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Mục tiêu chi tiết (tùy chọn)',
                  hintText: 'Chuyến đi 3 ngày 2 đêm, đặt vé xe...',
                  prefixIcon: Icon(Icons.track_changes_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minContributionController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Mức đóng góp tối thiểu mỗi lần (tùy chọn)',
                  hintText: 'Ví dụ: 50000',
                  prefixIcon: Icon(Icons.arrow_circle_down_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maxWithdrawController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Hạn mức rút mỗi lần tối đa (tùy chọn)',
                  hintText: 'Ví dụ: 2000000',
                  prefixIcon: Icon(Icons.arrow_circle_up_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ruleController,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Quy tắc đóng góp (tùy chọn)',
                  hintText: 'Đóng vào thứ 6 hàng tuần, chia đều...',
                  prefixIcon: Icon(Icons.rule_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Tạo Quỹ Nhóm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
