import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/ekyc_profile.dart';
import '../../providers/ekyc_provider.dart';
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
    final isSuccess = profile?.isVerified ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kết quả định danh'),
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isSuccess ? Colors.green.shade50 : Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSuccess ? Icons.check_circle : Icons.cancel,
                    size: 54,
                    color: isSuccess ? Colors.green : Colors.red,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isSuccess ? 'Định danh eKYC thành công!' : 'Định danh không thành công',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isSuccess
                    ? 'Tài khoản của bạn đã được xác thực danh tính đầy đủ.'
                    : (profile?.rejectionReason ??
                        errorText ??
                        'Hồ sơ không đáp ứng yêu cầu. Vui lòng thử lại.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isSuccess ? Colors.grey.shade600 : Colors.red.shade700,
                ),
              ),
              const SizedBox(height: 28),

              if (isSuccess && profile != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow('Số CCCD', profile!.idCardNumber ?? '-'),
                      const Divider(height: 20),
                      _buildInfoRow('Họ và tên', profile!.fullName ?? '-'),
                      const Divider(height: 20),
                      _buildInfoRow('Ngày sinh', profile!.dateOfBirth ?? '-'),
                      const Divider(height: 20),
                      _buildInfoRow('Giới tính', profile!.gender ?? '-'),
                      const Divider(height: 20),
                      _buildInfoRow('Địa chỉ', profile!.address ?? '-'),
                      if (profile!.verifiedAt != null) ...[
                        const Divider(height: 20),
                        _buildInfoRow(
                          'Thời gian duyệt',
                          DateFormat('dd/MM/yyyy HH:mm').format(profile!.verifiedAt!),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const Spacer(),

              if (isSuccess)
                ElevatedButton(
                  onPressed: () {
                    ref.read(ekycProvider.notifier).reset();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Hoàn tất',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    ref.read(ekycProvider.notifier).reset();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const EkycIntroScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Thử lại',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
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
          width: 110,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
