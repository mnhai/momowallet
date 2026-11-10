import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../features/expense/screens/spending_stats_screen.dart';
import '../../features/notification/widgets/notification_badge_icon.dart';
import '../../models/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentTabIndex = 0;
  int _historyFilterIndex = 0; // 0: Tất cả, 1: Chuyển, 2: Nạp, 3: Rút

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletProvider.notifier).fetchWallet();
      ref.read(transactionsProvider.notifier).fetchTransactions();
    });
  }

  String _formatCurrency(int amount) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(amount)}đ';
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Đăng xuất', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authStateProvider.notifier).logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.bgDanger,
              foregroundColor: AppTheme.textDanger,
              elevation: 0,
            ),
            child: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface2,
      body: SafeArea(
        child: Column(
          children: [
            // Nội dung tab hiện tại
            Expanded(
              child: IndexedStack(
                index: _currentTabIndex,
                children: [
                  _buildWalletTab(),
                  _buildHistoryTab(),
                  const SpendingStatsScreen(),
                  _buildProfileTab(),
                ],
              ),
            ),

            // Bottom Navigation chuẩn DESIGN.md (.nv)
            _buildBottomNavigation(),
          ],
        ),
      ),
    );
  }

  // ================= TAB 1: VÍ & TRANG CHỦ (Home_Wallet/dashboard.md) =================
  Widget _buildWalletTab() {
    final authState = ref.watch(authStateProvider);
    final walletState = ref.watch(walletProvider);
    final isVisible = ref.watch(isBalanceVisibleProvider);
    final user = authState.user;
    final wallet = walletState.wallet;

    final nameInitials = (user?.fullName != null && user!.fullName.isNotEmpty)
        ? user.fullName.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
        : 'Ví';

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(walletProvider.notifier).fetchWallet();
        await ref.read(transactionsProvider.notifier).fetchTransactions();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Bar: Avatar initials (.ic) + Xin chào / Tên + Bell
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppTheme.bgAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      nameInitials,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Xin chào',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                      Text(
                        user?.fullName ?? 'Người dùng',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const NotificationBadgeIcon(),
              ],
            ),

            const SizedBox(height: 10),

            // Hero Card (.hero)
            Container(
              decoration: BoxDecoration(
                color: AppTheme.fillAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Số dư ví',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.onAccent,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          ref.read(isBalanceVisibleProvider.notifier).state = !isVisible;
                        },
                        child: Icon(
                          isVisible ? Icons.visibility : Icons.visibility_off,
                          size: 18,
                          color: AppTheme.onAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isVisible ? _formatCurrency(wallet?.availableBalance ?? 0) : '******** đ',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.onAccent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hạn mức chuyển còn 49.000.000đ/ngày',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Quick Actions (.g4): Chuyển, Nạp, Rút, Thanh toán
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildG4ActionItem(
                  icon: Icons.send_rounded,
                  label: 'Chuyển',
                  onTap: () => Navigator.pushNamed(context, '/transfer'),
                ),
                _buildG4ActionItem(
                  icon: Icons.add_rounded,
                  label: 'Nạp',
                  onTap: () => Navigator.pushNamed(context, '/topup'),
                ),
                _buildG4ActionItem(
                  icon: Icons.account_balance_rounded,
                  label: 'Rút',
                  onTap: () => Navigator.pushNamed(context, '/withdraw'),
                ),
                _buildG4ActionItem(
                  icon: Icons.credit_card_rounded,
                  label: 'Thanh toán',
                  onTap: () => Navigator.pushNamed(context, '/bnpl'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Services Grid (.g4 3 columns): Tiết kiệm, Quỹ nhóm, Trả sau (.cd)
            Row(
              children: [
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.savings_outlined,
                    label: 'Tiết kiệm',
                    onTap: () => Navigator.pushNamed(context, '/savings'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.groups_outlined,
                    label: 'Quỹ nhóm',
                    onTap: () => Navigator.pushNamed(context, '/group-funds'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.access_time_rounded,
                    label: 'Trả sau',
                    onTap: () => Navigator.pushNamed(context, '/bnpl'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Section: Gần đây (.mu)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Gần đây',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                InkWell(
                  onTap: () => setState(() => _currentTabIndex = 1),
                  child: const Text(
                    'Xem tất cả',
                    style: TextStyle(fontSize: 11, color: AppTheme.textAccent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Danh sách giao dịch gần đây (.rw)
            _buildRecentTransactionsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildG4ActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: const BoxDecoration(
                color: AppTheme.bgAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: AppTheme.textAccent),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface1,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border, width: 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppTheme.textPrimary),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsList() {
    final txState = ref.watch(transactionsProvider);

    if (txState.isLoading && txState.transactions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (txState.transactions.isEmpty) {
      // Fallback mockup items matching DESIGN.md
      return Column(
        children: [
          _buildTransactionRow(
            icon: Icons.north_east_rounded,
            title: 'Nguyễn V* A',
            time: '09:30',
            amountText: '-1.000.000',
            isPositive: false,
          ),
          _buildTransactionRow(
            icon: Icons.south_west_rounded,
            title: 'Vietcombank',
            time: 'Đang xử lý',
            amountText: '+500.000',
            isPositive: true,
            isPending: true,
          ),
        ],
      );
    }

    final recent = txState.transactions.take(4).toList();
    return Column(
      children: recent.map((tx) {
        final isReceived = tx.type == 'TOPUP';
        final title = tx.counterpartyInfo?.name ?? tx.note ?? (tx.type == 'TRANSFER' ? 'Chuyển tiền' : tx.type);
        final timeStr = tx.createdAt != null ? DateFormat('HH:mm').format(tx.createdAt!) : '09:30';
        return _buildTransactionRow(
          icon: isReceived ? Icons.south_west_rounded : Icons.north_east_rounded,
          title: title,
          time: timeStr,
          amountText: '${isReceived ? "+" : "-"}${_formatCurrency(tx.amount)}',
          isPositive: isReceived,
          isPending: tx.status == 'PENDING',
        );
      }).toList(),
    );
  }

  Widget _buildTransactionRow({
    required IconData icon,
    required String title,
    required String time,
    required String amountText,
    required bool isPositive,
    bool isPending = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppTheme.bgAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: AppTheme.textAccent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    if (isPending) ...[
                      Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.bgWarning,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Đang xử lý',
                          style: TextStyle(fontSize: 9, color: AppTheme.textWarning),
                        ),
                      ),
                    ] else
                      Text(
                        time,
                        style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            amountText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isPositive ? AppTheme.textSuccess : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ================= TAB 2: LỊCH SỬ GIAO DỊCH (Transactions/transaction-history.md) =================
  Widget _buildHistoryTab() {
    final txState = ref.watch(transactionsProvider);
    final chips = ['Tất cả', 'Chuyển', 'Nạp', 'Rút'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Lịch sử + filter icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 18),
              const Text(
                'Lịch sử',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list, size: 18, color: AppTheme.textSecondary),
                onPressed: () {},
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Chips filter (.ch, .sel)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: chips.asMap().entries.map((entry) {
                final isSelected = entry.key == _historyFilterIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => setState(() => _historyFilterIndex = entry.key),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.fillAccent : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected ? Colors.transparent : AppTheme.borderStrong,
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected ? AppTheme.onAccent : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          // Danh sách giao dịch
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await ref.read(transactionsProvider.notifier).fetchTransactions();
              },
              child: txState.isLoading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  : ListView(
                      children: [
                        const Text(
                          'Hôm nay',
                          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        _buildTransactionRow(
                          icon: Icons.north_east_rounded,
                          title: 'Nguyễn V* A',
                          time: 'Ăn uống · 09:30',
                          amountText: '-1.000.000',
                          isPositive: false,
                        ),
                        _buildTransactionRow(
                          icon: Icons.south_west_rounded,
                          title: 'Vietcombank',
                          time: 'Đang xử lý',
                          amountText: '+500.000',
                          isPositive: true,
                          isPending: true,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Hôm qua',
                          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        _buildTransactionRow(
                          icon: Icons.south_west_rounded,
                          title: 'Trần T* B',
                          time: 'Nhận tiền',
                          amountText: '+200.000',
                          isPositive: true,
                        ),
                        _buildTransactionRow(
                          icon: Icons.account_balance_rounded,
                          title: 'Techcombank',
                          time: 'Rút tiền',
                          amountText: '-2.000.000',
                          isPositive: false,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= TAB 4: TÔI (PROFILE & SETTINGS) =================
  Widget _buildProfileTab() {
    final authState = ref.watch(authStateProvider);
    final user = authState.user;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Thông tin cá nhân
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppTheme.bgAccent,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.person, size: 28, color: AppTheme.textAccent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? 'Người dùng',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.phone ?? '',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: user?.ekycStatus == 'VERIFIED' ? AppTheme.bgSuccess : AppTheme.bgWarning,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  user?.ekycStatus == 'VERIFIED' ? 'Đã eKYC' : 'Chưa eKYC',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: user?.ekycStatus == 'VERIFIED' ? AppTheme.textSuccess : AppTheme.textWarning,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Card Liên kết ngân hàng
          _buildMenuRow(
            icon: Icons.account_balance,
            title: 'Ngân hàng liên kết',
            subtitle: 'Quản lý thẻ & tài khoản ngân hàng',
            onTap: () => Navigator.pushNamed(context, '/banks'),
          ),

          // Card Định danh eKYC
          _buildMenuRow(
            icon: Icons.verified_user_outlined,
            title: 'Định danh điện tử (eKYC)',
            subtitle: 'Xác thực CCCD để nâng hạn mức giao dịch',
            onTap: () => Navigator.pushNamed(context, '/ekyc'),
          ),

          // Card Hạn mức chi tiêu
          _buildMenuRow(
            icon: Icons.tune,
            title: 'Thiết lập hạn mức chi tiêu',
            subtitle: 'Cài đặt cảnh báo khi chi tiêu vượt ngưỡng',
            onTap: () => Navigator.pushNamed(context, '/expense/limits'),
          ),

          // Card Quản lý nợ BNPL
          _buildMenuRow(
            icon: Icons.credit_score,
            title: 'Ví trả sau (BNPL)',
            subtitle: 'Hạn mức và lịch thanh toán hóa đơn',
            onTap: () => Navigator.pushNamed(context, '/bnpl'),
          ),

          const SizedBox(height: 20),

          // Nút Đăng xuất (.b2)
          OutlinedButton(
            onPressed: _handleLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textDanger,
              side: const BorderSide(color: AppTheme.bgDanger, width: 1),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: const Text('Đăng xuất tài khoản'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border, width: 0.5),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppTheme.bgAccent,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppTheme.textAccent),
        ),
        title: Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
        trailing: const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
        onTap: onTap,
      ),
    );
  }

  // ================= BOTTOM NAVIGATION (.nv) =================
  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface2,
        border: Border(top: BorderSide(color: AppTheme.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Ví'),
          _buildNavItem(1, Icons.receipt_long_outlined, Icons.receipt_long, 'Lịch sử'),
          _buildNavItem(2, Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, 'Chi tiêu'),
          _buildNavItem(3, Icons.person_outline, Icons.person, 'Tôi'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData unselectedIcon, IconData selectedIcon, String label) {
    final isSelected = _currentTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentTabIndex = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : unselectedIcon,
              size: 20,
              color: isSelected ? AppTheme.textAccent : AppTheme.textMuted,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                color: isSelected ? AppTheme.textAccent : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
