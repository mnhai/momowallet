import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ekyc_provider.dart';
import '../../widgets/mockup_widgets.dart';
import 'ekyc_capture_screen.dart';
import 'ekyc_result_screen.dart';

class EkycIntroScreen extends ConsumerStatefulWidget {
  const EkycIntroScreen({super.key});

  @override
  ConsumerState<EkycIntroScreen> createState() => _EkycIntroScreenState();
}

class _EkycIntroScreenState extends ConsumerState<EkycIntroScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(ekycProvider.notifier).loadMyEkyc();
    });
  }

  Future<void> _handleQuickDemoEkyc() async {
    try {
      final profile = await ref.read(ekycProvider.notifier).completeDemoEkyc();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EkycResultScreen(profile: profile),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Không thể hoàn tất eKYC mẫu: ${e.toString().replaceAll('Exception:', '').trim()}',
          ),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  Future<void> _handleStepByStepDemo() async {
    try {
      await ref.read(ekycProvider.notifier).startSession();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const EkycCaptureScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception:', '').trim()),
          backgroundColor: AppTheme.textDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ekycState = ref.watch(ekycProvider);
    final authUser = ref.watch(authStateProvider).user;
    final verifiedProfile = ekycState.verifiedProfile;
    final isAlreadyVerified = (verifiedProfile?.isVerified ?? false) ||
        (authUser?.ekycStatus.toUpperCase() == 'VERIFIED');
    final isInitialLoading = ekycState.isLoading && !isAlreadyVerified && verifiedProfile == null;

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Định danh điện tử (eKYC)',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero badge
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: isAlreadyVerified ? AppTheme.bgSuccess : AppTheme.bgAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isAlreadyVerified
                            ? Icons.verified_user_rounded
                            : Icons.badge_outlined,
                        size: 30,
                        color: isAlreadyVerified ? AppTheme.textSuccess : AppTheme.textAccent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MockupStatusPill(
                      text: isAlreadyVerified ? 'Đã định danh' : 'Chế độ thử nghiệm',
                      type: isAlreadyVerified ? MockupPillType.ok : MockupPillType.accent,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAlreadyVerified
                          ? 'Tài khoản đã được xác thực eKYC'
                          : 'Xác thực danh tính mẫu (không cần máy ảnh)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAlreadyVerified
                          ? 'Hồ sơ của bạn đã được duyệt và nâng hạn mức giao dịch đầy đủ.'
                          : 'Môi trường thử nghiệm không yêu cầu chụp ảnh thật. Hệ thống sẽ dùng bộ hồ sơ CCCD mẫu để xác thực tự động.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              if (isInitialLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (isAlreadyVerified) ...[
                if (verifiedProfile != null) ...[
                  const MockupSectionTitle(title: 'Thông tin đã xác thực'),
                  MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        mockupKeyValue('Số CCCD', verifiedProfile.idCardNumber ?? '-'),
                        const SizedBox(height: 8),
                        mockupKeyValue('Họ và tên', verifiedProfile.fullName ?? '-'),
                        const SizedBox(height: 8),
                        mockupKeyValue('Ngày sinh', verifiedProfile.dateOfBirth ?? '-'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  MockupPrimaryButton(
                    label: 'Xem chi tiết hồ sơ eKYC',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EkycResultScreen(profile: verifiedProfile),
                        ),
                      );
                    },
                  ),
                ] else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
              ] else ...[
                mockupWarningBanner(
                  'Chế độ Sandbox: Bỏ qua bước chụp ảnh bằng camera. Chọn "Định danh mẫu nhanh" để xác thực ngay lập tức.',
                ),
                const SizedBox(height: 12),

                const MockupSectionTitle(title: 'Quy trình định danh mẫu'),
                MockupCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildStepTile(
                        icon: Icons.credit_card,
                        title: 'Bước 1: CCCD mặt trước (mẫu)',
                        subtitle: 'Tự động gán ảnh mẫu CCCD hợp lệ',
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildStepTile(
                        icon: Icons.flip_to_back,
                        title: 'Bước 2: CCCD mặt sau (mẫu)',
                        subtitle: 'Tự động gán ảnh mặt sau hợp lệ',
                      ),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildStepTile(
                        icon: Icons.face_retouching_natural,
                        title: 'Bước 3: Chân dung (mẫu)',
                        subtitle: 'Đối chiếu khuôn mặt mẫu & duyệt tự động',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                MockupPrimaryButton(
                  label: 'Định danh mẫu nhanh (Bỏ qua ảnh)',
                  icon: Icons.flash_on_rounded,
                  isLoading: ekycState.isLoading,
                  onPressed: ekycState.isLoading ? null : _handleQuickDemoEkyc,
                ),
                const SizedBox(height: 8),
                MockupSecondaryButton(
                  label: 'Mô phỏng từng bước (3 bước mẫu)',
                  onPressed: ekycState.isLoading ? null : _handleStepByStepDemo,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppTheme.bgAccent,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppTheme.textAccent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 12.5,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
