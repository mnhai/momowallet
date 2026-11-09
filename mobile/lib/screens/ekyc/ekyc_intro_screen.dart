import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/ekyc_provider.dart';
import 'ekyc_capture_screen.dart';

class EkycIntroScreen extends ConsumerWidget {
  const EkycIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ekycState = ref.watch(ekycProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Định danh điện tử (eKYC)'),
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
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 54,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Xác thực danh tính an toàn',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Để nâng cao hạn mức giao dịch và bảo vệ tài khoản, vui lòng hoàn tất quy trình định danh eKYC theo quy định.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              _buildStepTile(
                icon: Icons.credit_card,
                title: 'Bước 1: Chụp mặt trước CCCD',
                subtitle: 'Giấy tờ còn hạn, không lóa sáng, không cắt góc',
              ),
              const SizedBox(height: 16),
              _buildStepTile(
                icon: Icons.flip_to_back,
                title: 'Bước 2: Chụp mặt sau CCCD',
                subtitle: 'Rõ ràng thông tin đặc điểm nhận dạng và mã vạch',
              ),
              const SizedBox(height: 16),
              _buildStepTile(
                icon: Icons.face_retouching_natural,
                title: 'Bước 3: Chụp ảnh chân dung',
                subtitle: 'Khuôn mặt ngay ngắn, không đeo kính râm hay khẩu trang',
              ),
              const Spacer(),
              if (ekycState.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    ekycState.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              ElevatedButton(
                onPressed: ekycState.isLoading
                    ? null
                    : () async {
                        try {
                          await ref.read(ekycProvider.notifier).startSession();
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const EkycCaptureScreen(),
                              ),
                            );
                          }
                        } catch (_) {
                          // error handled in provider
                        }
                      },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: ekycState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Bắt đầu định danh',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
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
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.blueAccent),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
