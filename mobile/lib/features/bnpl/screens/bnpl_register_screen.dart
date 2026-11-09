import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/auth_provider.dart';
import '../../../screens/ekyc/ekyc_intro_screen.dart';
import '../providers/bnpl_provider.dart';

class BnplRegisterScreen extends ConsumerStatefulWidget {
  const BnplRegisterScreen({super.key});

  @override
  ConsumerState<BnplRegisterScreen> createState() => _BnplRegisterScreenState();
}

class _BnplRegisterScreenState extends ConsumerState<BnplRegisterScreen> {
  bool _agreedToTerms = false;
  bool _isLoading = false;

  void _onRegister() async {
    final authState = ref.read(authStateProvider);
    final user = authState.user;

    // Check eKYC status
    if (user != null && user.ekycStatus != 'VERIFIED') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Yêu cầu định danh eKYC'),
          content: const Text(
            'Để đăng ký và kích hoạt Ví Trả Sau, bạn cần hoàn tất xác thực thông tin định danh điện tử (eKYC).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Để sau'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EkycIntroScreen()),
                );
              },
              child: const Text('Xác thực ngay'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final notifier = ref.read(bnplActionProvider.notifier);
    final res = await notifier.register(termsVersion: '1.0');
    setState(() => _isLoading = false);

    if (res != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng ký Ví Trả Sau thành công! Hạn mức ban đầu 2.000.000đ')),
      );
      Navigator.pop(context);
    } else if (mounted) {
      final state = ref.read(bnplActionProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error?.toString() ?? 'Đăng ký thất bại. Vui lòng thử lại.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kích Hoạt Ví Trả Sau'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.account_balance_wallet, size: 72, color: Colors.blue),
            const SizedBox(height: 16),
            const Text(
              'Ví Trả Sau (BNPL)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mua trước, trả sau tiện lợi. Chi tiêu trước - thanh toán sau với 0% lãi suất trong hạn.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            _buildBenefitItem(
              Icons.stars,
              'Hạn mức khởi điểm',
              'Được cấp ngay 2.000.000đ khi hoàn tất đăng ký.',
            ),
            _buildBenefitItem(
              Icons.timer,
              'Miễn lãi lên đến 45 ngày',
              'Kỳ sao kê ngày 1, đến hạn thanh toán ngày 10 tháng kế tiếp.',
            ),
            _buildBenefitItem(
              Icons.payment,
              'Thanh toán đa dạng dịch vụ',
              'Nạp điện thoại, điện EVN, nước sinh hoạt, cước Internet chỉ trong vài giây.',
            ),
            _buildBenefitItem(
              Icons.verified_user,
              'An toàn & Minh bạch',
              'Không phí ẩn. Dễ dàng tra cứu dư nợ và sao kê chi tiết.',
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Checkbox(
                  value: _agreedToTerms,
                  onChanged: (val) {
                    setState(() => _agreedToTerms = val ?? false);
                  },
                ),
                const Expanded(
                  child: Text(
                    'Tôi đã đọc, hiểu và đồng ý với Điều khoản & Điều kiện sử dụng dịch vụ Ví Trả Sau phiên bản 1.0.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _agreedToTerms && !_isLoading ? _onRegister : null,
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
                  : const Text('Kích Hoạt Ngay', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitItem(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.blue.shade50,
            child: Icon(icon, size: 20, color: Colors.blue.shade700),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
