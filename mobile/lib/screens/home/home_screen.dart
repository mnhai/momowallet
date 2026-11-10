import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/notification/widgets/notification_badge_icon.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/wallet_balance_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletProvider.notifier).fetchWallet();
    });
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authStateProvider.notifier).logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Đăng xuất', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
              child: Text(
                (user?.fullName != null && user!.fullName.isNotEmpty)
                    ? user.fullName.substring(0, 1).toUpperCase()
                    : 'U',
                style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.fullName ?? 'Người dùng',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Text(
                        user?.phone ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.green, width: 0.5),
                        ),
                        child: Text(
                          user?.ekycStatus == 'VERIFIED' ? 'Đã eKYC' : 'Chưa eKYC',
                          style: TextStyle(fontSize: 10, color: Colors.green[800], fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const NotificationBadgeIcon(),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.black54),
            tooltip: 'Đăng xuất',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(walletProvider.notifier).fetchWallet();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thẻ số dư ví chính
              const WalletBalanceCard(),

              // Hàng phím chức năng nhanh
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildQuickAction(
                      icon: Icons.add_circle_outline,
                      label: 'Nạp tiền',
                      color: Colors.blue,
                      onTap: () => Navigator.pushNamed(context, '/topup'),
                    ),
                    _buildQuickAction(
                      icon: Icons.arrow_circle_up_outlined,
                      label: 'Rút tiền',
                      color: Colors.orange,
                      onTap: () => Navigator.pushNamed(context, '/withdraw'),
                    ),
                    _buildQuickAction(
                      icon: Icons.swap_horiz,
                      label: 'Chuyển tiền',
                      color: Colors.green,
                      onTap: () => Navigator.pushNamed(context, '/transfer'),
                    ),
                    _buildQuickAction(
                      icon: Icons.account_balance,
                      label: 'Ngân hàng',
                      color: Colors.purple,
                      onTap: () => Navigator.pushNamed(context, '/banks'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Danh mục dịch vụ chính
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Dịch vụ & Tính năng',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _buildFeatureCard(
                      icon: Icons.groups_rounded,
                      color: Colors.blue[700]!,
                      title: 'Quỹ Nhóm (Group Fund)',
                      subtitle: 'Tiết kiệm chung, quản lý quỹ và chia tiền nhóm',
                      badge: 'Nổi bật',
                      badgeColor: Colors.blue,
                      onTap: () => Navigator.pushNamed(context, '/group-funds'),
                    ),
                    const SizedBox(height: 12),
                    _buildFeatureCard(
                      icon: Icons.savings_rounded,
                      color: Colors.teal[700]!,
                      title: 'Tiết Kiệm & Ví Tài Lộc',
                      subtitle: 'Gửi tiết kiệm có kỳ hạn hoặc tích lũy sinh lời mỗi ngày',
                      badge: 'Sinh lời',
                      badgeColor: Colors.teal,
                      onTap: () => Navigator.pushNamed(context, '/savings'),
                    ),
                    const SizedBox(height: 12),
                    _buildFeatureCard(
                      icon: Icons.credit_card_rounded,
                      color: Colors.deepPurple[700]!,
                      title: 'Ví Trả Sau (BNPL)',
                      subtitle: 'Hạn mức đến 5.000.000 đ, chi tiêu trước trả tiền sau',
                      badge: 'Miễn lãi',
                      badgeColor: Colors.deepPurple,
                      onTap: () => Navigator.pushNamed(context, '/bnpl'),
                    ),
                    const SizedBox(height: 12),
                    _buildFeatureCard(
                      icon: Icons.pie_chart_rounded,
                      color: Colors.amber[800]!,
                      title: 'Quản Lý Chi Tiêu & Hạn Mức',
                      subtitle: 'Theo dõi chi tiêu theo danh mục, đặt ngưỡng cảnh báo',
                      badge: 'Quản lý',
                      badgeColor: Colors.amber[800]!,
                      onTap: () => Navigator.pushNamed(context, '/expense/stats'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Colors.black26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

