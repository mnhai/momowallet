import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/mockup_widgets.dart';
import '../models/spending_limit.dart';
import '../providers/expense_provider.dart';

class SpendingLimitsScreen extends ConsumerStatefulWidget {
  const SpendingLimitsScreen({super.key});

  @override
  ConsumerState<SpendingLimitsScreen> createState() => _SpendingLimitsScreenState();
}

class _SpendingLimitsScreenState extends ConsumerState<SpendingLimitsScreen> {
  final _amountController = TextEditingController(text: '6000000');
  String _selectedPeriodType = 'MONTH'; // 'MONTH' or 'WEEK'
  bool _isSaving = false;

  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final state = ref.read(spendingLimitsProvider);
      if (!state.isLoading) {
        ref.read(spendingLimitsProvider.notifier).loadLimits();
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String get _periodDisplayLabel =>
      _selectedPeriodType == 'WEEK' ? 'Theo tuần' : 'Theo tháng';

  String _formatDateVi(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  String _periodTitle(SpendingLimitModel limit) {
    final dt = DateTime.tryParse(limit.startDate);
    if (limit.periodType.toUpperCase() == 'WEEK') {
      return 'Tuần (${_formatDateVi(limit.startDate)} - ${_formatDateVi(limit.endDate)})';
    }
    if (dt != null) {
      return 'Tháng ${dt.month}/${dt.year}';
    }
    return 'Hạn mức ${limit.periodType}';
  }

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

  String? _extractErrorCode(Object err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] is Map && data['error']['code'] != null) {
        return data['error']['code'].toString();
      }
    }
    return null;
  }

  Future<void> _pickPeriod() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surface0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Chọn kỳ áp dụng',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              MockupListRow(
                icon: Icons.calendar_month_outlined,
                title: 'Theo tháng',
                subtitle: 'Từ ngày 01 đến cuối tháng hiện tại',
                trailing: _selectedPeriodType == 'MONTH'
                    ? const Icon(Icons.check_circle, size: 18, color: AppTheme.fillAccent)
                    : null,
                onTap: () => Navigator.pop(ctx, 'MONTH'),
              ),
              MockupListRow(
                icon: Icons.date_range_outlined,
                title: 'Theo tuần',
                subtitle: 'Từ Thứ 2 đến Chủ nhật tuần hiện tại',
                trailing: _selectedPeriodType == 'WEEK'
                    ? const Icon(Icons.check_circle, size: 18, color: AppTheme.fillAccent)
                    : null,
                onTap: () => Navigator.pop(ctx, 'WEEK'),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() => _selectedPeriodType = picked);
    }
  }

  (String, String) _computePeriodRange() {
    final now = DateTime.now();
    if (_selectedPeriodType == 'WEEK') {
      final monday = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - DateTime.monday));
      final sunday = monday.add(const Duration(days: 6));
      return (
        DateFormat('yyyy-MM-dd').format(monday),
        DateFormat('yyyy-MM-dd').format(sunday),
      );
    }
    final first = DateTime(now.year, now.month, 1);
    final last = DateTime(now.year, now.month + 1, 0);
    return (
      DateFormat('yyyy-MM-dd').format(first),
      DateFormat('yyyy-MM-dd').format(last),
    );
  }

  Future<void> _handleSaveLimit({bool acknowledgeBelowSpent = false}) async {
    final clean = _amountController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('đ', '')
        .trim();
    final amount = int.tryParse(clean) ?? 0;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số tiền hạn mức hợp lệ'),
          backgroundColor: AppTheme.textDanger,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final (startDate, endDate) = _computePeriodRange();

      await ref.read(spendingLimitsProvider.notifier).createLimit(
            periodType: _selectedPeriodType,
            amount: amount,
            startDate: startDate,
            endDate: endDate,
            acknowledgeBelowSpent: acknowledgeBelowSpent,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu hạn mức chi tiêu thành công!'),
            backgroundColor: AppTheme.textSuccess,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      if (!acknowledgeBelowSpent && _extractErrorCode(e) == 'LIMIT_BELOW_SPENT') {
        setState(() => _isSaving = false);
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Text('Hạn mức thấp hơn số đã chi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            content: const Text(
              'Hạn mức mới thấp hơn tổng chi tiêu đã phát sinh trong kỳ. Bạn có vẫn muốn áp dụng và nhận cảnh báo ngay không?',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Xác nhận lưu'),
              ),
            ],
          ),
        );
        if (confirm == true && mounted) {
          await _handleSaveLimit(acknowledgeBelowSpent: true);
        }
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractError(e)),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteLimit(SpendingLimitModel limit) async {
    try {
      await ref.read(spendingLimitsProvider.notifier).deleteLimit(limit.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa hạn mức chi tiêu')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractError(e)),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final limitsAsync = ref.watch(spendingLimitsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Hạn mức chi tiêu',
        onBack: () => Navigator.of(context).pop(),
        rightAction: MockupDotsAction(
          onTap: () => ref.read(spendingLimitsProvider.notifier).loadLimits(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(spendingLimitsProvider.notifier).loadLimits(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                limitsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (err, _) => MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Không thể tải danh sách hạn mức chi tiêu',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        MockupSecondaryButton(
                          label: 'Thử lại',
                          onPressed: () => ref.read(spendingLimitsProvider.notifier).loadLimits(),
                        ),
                      ],
                    ),
                  ),
                  data: (limits) {
                    final activeLimits = limits.where((l) => l.status == 'ACTIVE').toList();
                    if (activeLimits.isEmpty) {
                      return const MockupCard(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chưa có hạn mức chi tiêu nào đang áp dụng',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Thiết lập hạn mức bên dưới để nhận cảnh báo ở mốc 80% và 100%.',
                              style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      );
                    }

                    return Column(
                      children: activeLimits.map((limit) {
                        final pct = limit.percentage;
                        final pillType = pct >= 100
                            ? MockupPillType.er
                            : pct >= 80
                                ? MockupPillType.wn
                                : MockupPillType.ok;
                        final pillText = pct >= 100
                            ? 'Đã vượt hạn mức'
                            : pct >= 80
                                ? 'Đã dùng hơn 80%'
                                : 'Trong hạn mức (${pct.toStringAsFixed(0)}%)';
                        final barColor = pct >= 100
                            ? AppTheme.textDanger
                            : pct >= 80
                                ? AppTheme.bgWarning
                                : AppTheme.fillAccent;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: MockupCard(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _periodTitle(limit),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                    MockupStatusPill(text: pillText, type: pillType),
                                    const SizedBox(width: 6),
                                    Semantics(
                                      label: 'Xóa hạn mức',
                                      button: true,
                                      child: InkWell(
                                        onTap: () => _deleteLimit(limit),
                                        child: const Icon(Icons.delete_outline, size: 16, color: AppTheme.textMuted),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Đã chi', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                                    Text(
                                      '${currencyFormatter.format(limit.spentInPeriod)} / ${currencyFormatter.format(limit.amount)}đ',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                MockupProgressBar(
                                  progress: (pct / 100).clamp(0.0, 1.0),
                                  color: barColor,
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Section: Tạo hạn mức mới
                const MockupSectionTitle(title: 'Tạo hạn mức mới'),
                const SizedBox(height: 4),

                // Field 1: Kỳ áp dụng (interactive)
                Semantics(
                  label: 'Chọn kỳ áp dụng $_periodDisplayLabel',
                  button: true,
                  child: InkWell(
                    onTap: _pickPeriod,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.surface2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Kỳ: $_periodDisplayLabel',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.textSecondary),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Field 2: Số tiền
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surface2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Số tiền: ',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            hintText: '0',
                          ),
                        ),
                      ),
                      const Text('đ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                mockupWarningBanner('Thấp hơn mức đã chi sẽ cần bạn xác nhận lại.'),

                const SizedBox(height: 16),

                MockupPrimaryButton(
                  label: 'Lưu hạn mức',
                  isLoading: _isSaving,
                  onPressed: () => _handleSaveLimit(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
