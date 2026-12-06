import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../screens/ekyc/ekyc_intro_screen.dart';
import '../../../widgets/mockup_widgets.dart';
import '../providers/bnpl_provider.dart';

class BnplRegisterScreen extends ConsumerStatefulWidget {
  const BnplRegisterScreen({super.key});

  @override
  ConsumerState<BnplRegisterScreen> createState() => _BnplRegisterScreenState();
}

class _BnplRegisterScreenState extends ConsumerState<BnplRegisterScreen> {
  bool _agreedToTerms = true;
  bool _isLoading = false;

  String _extractErrorMessage(Object? err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] is Map && data['error']['message'] != null) {
        return data['error']['message'].toString();
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return err?.toString().replaceAll('Exception:', '').trim() ?? 'Đăng ký Ví trả sau thất bại';
  }

  Future<void> _onRegister() async {
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Vui lòng đồng ý điều khoản dịch vụ')),
        );
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(bnplActionProvider.notifier).register(termsVersion: '1.0');
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res != null) {
      final limitStr = NumberFormat('#,###', 'vi_VN').format(res.creditLimit);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Đăng ký Ví trả sau thành công! Hạn mức: ${limitStr}đ'),
            backgroundColor: AppTheme.textSuccess,
          ),
        );
      Navigator.pop(context);
    } else {
      final actionState = ref.read(bnplActionProvider);
      final errMsg = _extractErrorMessage(actionState.error);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppTheme.textDanger,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isEkycDone = authState.user?.ekycStatus.toUpperCase() == 'VERIFIED';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Đăng ký Ví trả sau',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MockupHeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ví trả sau (BNPL)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onAccent,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Hạn mức khởi điểm 2.000.000đ · Dùng khi chuyển khoản ví nội bộ',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const MockupListRow(
                icon: Icons.calendar_today_outlined,
                title: 'Hạn thanh toán',
                trailing: Text(
                  'Ngày 10 tháng kế tiếp',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ),
              const MockupListRow(
                icon: Icons.monetization_on_outlined,
                title: 'Phí kích hoạt',
                trailing: Text(
                  'Miễn phí (0đ)',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ),
              MockupListRow(
                icon: Icons.badge_outlined,
                title: 'Xác thực eKYC',
                subtitle: 'Bắt buộc trước khi kích hoạt',
                trailing: MockupStatusPill(
                  text: isEkycDone ? 'Đã xong' : 'Chưa xong',
                  type: isEkycDone ? MockupPillType.ok : MockupPillType.wn,
                ),
                onTap: isEkycDone
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const EkycIntroScreen()),
                        );
                      },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _agreedToTerms,
                      activeColor: AppTheme.fillAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Tôi đồng ý với điều khoản sử dụng Ví trả sau',
                      style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              MockupPrimaryButton(
                label: 'Kích hoạt Ví trả sau',
                isLoading: _isLoading,
                onPressed: (_isLoading || !isEkycDone) ? null : _onRegister,
              ),
              if (!isEkycDone) ...[
                const SizedBox(height: 8),
                mockupWarningBanner(
                  'Bạn cần hoàn tất định danh eKYC ở mục trên trước khi kích hoạt Ví trả sau.',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
