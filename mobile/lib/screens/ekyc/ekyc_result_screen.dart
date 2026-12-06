import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/ekyc_profile.dart';
import '../../providers/ekyc_provider.dart';
import '../../widgets/mockup_widgets.dart';
import 'ekyc_intro_screen.dart';

class EkycResultScreen extends ConsumerWidget {
  final EkycProfileModel? profile;
  final String? errorText;

  const EkycResultScreen({
    super.key,
    this.profile,
    this.errorText,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveProfile =
        errorText != null ? null : (profile ?? ref.watch(ekycProvider).verifiedProfile);
    final isSuccess = errorText == null && (effectiveProfile?.isVerified ?? false);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: const MockupHeader(
        title: 'Kết quả định danh',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: isSuccess ? AppTheme.bgSuccess : AppTheme.bgDanger,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSuccess ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        size: 34,
                        color: isSuccess ? AppTheme.textSuccess : AppTheme.textDanger,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MockupStatusPill(
                      text: isSuccess ? 'Thành công' : 'Không thành công',
                      type: isSuccess ? MockupPillType.ok : MockupPillType.er,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isSuccess ? 'Định danh eKYC thành công!' : 'Định danh không thành công',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSuccess
                          ? 'Tài khoản của bạn đã được xác thực danh tính đầy đủ.'
                          : (effectiveProfile?.rejectionReason ??
                              errorText ??
                              'Hồ sơ không đáp ứng yêu cầu. Vui lòng thử lại.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSuccess ? AppTheme.textSecondary : AppTheme.textDanger,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              if (isSuccess && effectiveProfile != null) ...[
                const MockupSectionTitle(title: 'Thông tin hồ sơ eKYC'),
                MockupCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildInfoRow('Số CCCD', effectiveProfile.idCardNumber ?? '-'),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildInfoRow('Họ và tên', effectiveProfile.fullName ?? '-'),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildInfoRow('Ngày sinh', effectiveProfile.dateOfBirth ?? '-'),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildInfoRow('Giới tính', effectiveProfile.gender ?? '-'),
                      const Divider(height: 16, color: AppTheme.border),
                      _buildInfoRow('Địa chỉ', effectiveProfile.address ?? '-'),
                      if (effectiveProfile.verifiedAt != null) ...[
                        const Divider(height: 16, color: AppTheme.border),
                        _buildInfoRow(
                          'Thời gian duyệt',
                          DateFormat('dd/MM/yyyy HH:mm')
                              .format(effectiveProfile.verifiedAt!.toLocal()),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                MockupPrimaryButton(
                  label: 'Hoàn tất',
                  onPressed: () {
                    ref.read(ekycProvider.notifier).reset();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ] else ...[
                const SizedBox(height: 8),
                MockupPrimaryButton(
                  label: 'Thử lại',
                  onPressed: () {
                    ref.read(ekycProvider.notifier).reset();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const EkycIntroScreen(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11.5),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 12,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
