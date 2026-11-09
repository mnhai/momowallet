import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/bnpl_profile_model.dart';
import '../models/payment_service_model.dart';
import '../providers/bnpl_provider.dart';
import 'bnpl_debts_screen.dart';
import 'bnpl_pay_service_screen.dart';
import 'bnpl_register_screen.dart';
import 'bnpl_repayment_screen.dart';

class BnplDashboardScreen extends ConsumerWidget {
  const BnplDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(bnplProfileProvider);
    final servicesAsync = ref.watch(bnplServicesProvider);
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví Trả Sau (BNPL)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Khoản nợ',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BnplDebtsScreen()),
              );
            },
          ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bnplProfileProvider);
            ref.invalidate(bnplServicesProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCreditCard(context, profile, currencyFormat),
                const SizedBox(height: 16),
                _buildActionButtons(context, profile),
                const SizedBox(height: 24),
                const Text(
                  'Thanh toán dịch vụ bằng Ví trả sau',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                servicesAsync.when(
                  data: (services) => _buildServicesGrid(context, services),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text('Lỗi tải dịch vụ: $err')),
                ),
              ],
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.credit_card_outlined, size: 80, color: Colors.blue),
                  const SizedBox(height: 16),
                  const Text(
                    'Bạn chưa kích hoạt Ví Trả Sau',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Đăng ký ngay để nhận hạn mức chi tiêu đến 2.000.000đ, miễn lãi đến 45 ngày!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BnplRegisterScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    ),
                    child: const Text('Kích Hoạt Ngay'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCreditCard(BuildContext context, BnplProfileModel profile, NumberFormat fmt) {
    Color statusColor = Colors.green;
    String statusText = 'Hoạt động';

    if (profile.status == 'RESTRICTED') {
      statusColor = Colors.red;
      statusText = 'Tạm khóa (Quá hạn)';
    } else if (profile.status == 'PENDING_REVIEW') {
      statusColor = Colors.orange;
      statusText = 'Chờ duyệt';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade800, Colors.deepPurple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.credit_card, color: Colors.white70),
                  SizedBox(width: 8),
                  Text(
                    'VÍ TRẢ SAU',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Hạn mức khả dụng', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            fmt.format(profile.availableLimit),
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tổng hạn mức', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Text(fmt.format(profile.creditLimit), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Đã sử dụng', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Text(fmt.format(profile.usedLimit), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hạn thanh toán', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Text('Ngày ${profile.dueDay} hàng tháng', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, BnplProfileModel profile) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BnplRepaymentScreen()),
              );
            },
            icon: const Icon(Icons.payment),
            label: const Text('Thanh Toán Nợ'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BnplDebtsScreen()),
              );
            },
            icon: const Icon(Icons.receipt_long),
            label: const Text('Khoản Nợ'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServicesGrid(BuildContext context, List<PaymentServiceModel> services) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: services.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.5,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) {
        final s = services[index];
        IconData icon = Icons.receipt;
        if (s.code.contains('PHONE')) icon = Icons.phone_android;
        if (s.code.contains('EVN') || s.code.contains('ELECTRICITY')) icon = Icons.bolt;
        if (s.code.contains('WATER')) icon = Icons.water_drop;
        if (s.code.contains('INTERNET')) icon = Icons.wifi;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BnplPayServiceScreen(service: s)),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 36, color: Colors.blue.shade700),
                  const SizedBox(height: 8),
                  Text(
                    s.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
