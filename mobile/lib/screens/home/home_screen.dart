import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_formatter.dart';
import '../../features/expense/providers/expense_provider.dart';
import '../../features/expense/screens/spending_stats_screen.dart';
import '../../features/notification/providers/notification_provider.dart';
import '../../features/notification/widgets/notification_badge_icon.dart';
import '../../models/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/skeleton_widgets.dart';
import '../transaction/transaction_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentTabIndex = 0;
  int _historyFilterIndex = 0; // 0: Tất cả, 1: Chuyển, 2: Nạp, 3: Rút
  String _historyStatusFilter = 'ALL'; // ALL, SUCCESS, PENDING, FAILED
  final _historySearchController = TextEditingController();
  String _historySearchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletProvider.notifier).fetchWallet();
      ref.read(transactionsProvider.notifier).fetchTransactions();
    });
  }

  @override
  void dispose() {
    _historySearchController.dispose();
    super.dispose();
  }

  Future<void> _refreshHomeData() async {
    ref.invalidate(unreadCountProvider);
    ref.invalidate(expenseStatsProvider);
    await Future.wait([
      ref.read(walletProvider.notifier).fetchWallet(),
      ref.read(transactionsProvider.notifier).fetchTransactions(),
    ]);
  }

  Future<void> _openRouteAndRefresh(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) {
      await _refreshHomeData();
    }
  }

  String _initials(String? fullName) {
    final parts = (fullName ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'VÍ';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatCurrency(int amount) => AppFormatter.vnd(amount);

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
    final txState = ref.watch(transactionsProvider);
    final isVisible = ref.watch(isBalanceVisibleProvider);
    final user = authState.user;
    final wallet = walletState.wallet;

    final nameInitials = _initials(user?.fullName);

    final now = DateTime.now();
    final todayTransferOut = txState.transactions.where((tx) {
      final dt = tx.createdAt?.toLocal();
      return dt != null &&
          dt.year == now.year &&
          dt.month == now.month &&
          dt.day == now.day &&
          tx.type.toUpperCase() == 'TRANSFER' &&
          !tx.isIncome &&
          tx.status.toUpperCase() == 'SUCCESS';
    }).fold<int>(0, (sum, tx) => sum + tx.amount);
    final remainingDailyTransfer = (50000000 - todayTransferOut).clamp(0, 50000000);

    return RefreshIndicator(
      onRefresh: _refreshHomeData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Bar: Avatar initials (.ic) + Xin chào / Tên + Bell
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppTheme.bgAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      nameInitials,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Xin chào',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      Text(
                        user?.fullName ?? 'Người dùng',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Số dư ví',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.onAccent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      IconButton(
                        tooltip: isVisible ? 'Ẩn số dư' : 'Hiện số dư',
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          ref.read(isBalanceVisibleProvider.notifier).state = !isVisible;
                        },
                        icon: Icon(
                          isVisible ? Icons.visibility : Icons.visibility_off,
                          size: 20,
                          color: AppTheme.onAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isVisible ? _formatCurrency(wallet?.availableBalance ?? 0) : '******** đ',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onAccent,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hạn mức chuyển còn ${_formatCurrency(remainingDailyTransfer)}/ngày',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.onAccentMuted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Quick Actions (.g4): Chuyển, Nạp, Rút, Ngân hàng
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildG4ActionItem(
                  icon: Icons.send_rounded,
                  label: 'Chuyển',
                  onTap: () => _openRouteAndRefresh('/transfer'),
                ),
                _buildG4ActionItem(
                  icon: Icons.add_rounded,
                  label: 'Nạp',
                  onTap: () => _openRouteAndRefresh('/topup'),
                ),
                _buildG4ActionItem(
                  icon: Icons.account_balance_rounded,
                  label: 'Rút',
                  onTap: () => _openRouteAndRefresh('/withdraw'),
                ),
                _buildG4ActionItem(
                  icon: Icons.account_balance_outlined,
                  label: 'Ngân hàng',
                  onTap: () => _openRouteAndRefresh('/banks'),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Services Grid (.g4 3 columns): Tiết kiệm, Quỹ nhóm, Trả sau (.cd)
            Row(
              children: [
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.savings_outlined,
                    label: 'Tiết kiệm',
                    onTap: () => _openRouteAndRefresh('/savings'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.groups_outlined,
                    label: 'Quỹ nhóm',
                    onTap: () => _openRouteAndRefresh('/group-funds'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildServiceCard(
                    icon: Icons.access_time_rounded,
                    label: 'Trả sau',
                    onTap: () => _openRouteAndRefresh('/bnpl'),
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
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Xem tất cả lịch sử giao dịch',
                  child: InkWell(
                    onTap: () => setState(() => _currentTabIndex = 1),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Text(
                        'Xem tất cả',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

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
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: const BoxDecoration(
                color: AppTheme.bgAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: AppTheme.textAccent),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface1,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border, width: 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: AppTheme.textPrimary),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsList() {
    final txState = ref.watch(transactionsProvider);

    if (txState.isLoading && txState.transactions.isEmpty) {
      return const SkeletonListCard(itemCount: 4);
    }

    if (txState.transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface1,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border, width: 0.5),
        ),
        child: const Text(
          'Chưa có giao dịch gần đây',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      );
    }

    final recent = txState.transactions.take(4).toList();
    return Column(
      children: recent.map((tx) {
        final isReceived = tx.isIncome;
        final title = _titleForTransaction(tx);
        final timeStr =
            tx.createdAt != null ? DateFormat('HH:mm').format(tx.createdAt!.toLocal()) : '--:--';
        return _buildTransactionRow(
          icon: _iconForTransaction(tx),
          title: title,
          time: timeStr,
          amountText: '${isReceived ? "+" : "-"}${_formatCurrency(tx.amount)}',
          isPositive: isReceived,
          isPending: tx.status.toUpperCase() == 'PENDING',
          isFailed: tx.status.toUpperCase() == 'FAILED',
          categoryName: tx.category?.nameVi,
          onTap: () => _openTransactionDetail(tx),
        );
      }).toList(),
    );
  }

  void _openTransactionDetail(TransactionModel tx) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(transaction: tx),
      ),
    );
  }

  String _titleForTransaction(TransactionModel tx) {
    final bank = tx.counterpartyInfo?.bankName;
    switch (tx.type.toUpperCase()) {
      case 'TOPUP':
        return (bank != null && bank.trim().isNotEmpty)
            ? 'Nạp tiền · ${bank.trim()}'
            : 'Nạp tiền vào ví';
      case 'WITHDRAW':
        return (bank != null && bank.trim().isNotEmpty)
            ? 'Rút tiền · ${bank.trim()}'
            : 'Rút tiền về ngân hàng';
      case 'TERM_DEPOSIT_OPEN':
        return 'Mở sổ tiết kiệm';
      case 'TERM_DEPOSIT_SETTLE':
        return 'Rút / tất toán tiết kiệm';
      case 'TAILOC_DEPOSIT':
        return 'Gửi Ví Tài Lộc';
      case 'TAILOC_WITHDRAW':
        return 'Rút Ví Tài Lộc';
      case 'GROUP_CONTRIBUTE':
        return 'Nạp quỹ nhóm';
      case 'GROUP_WITHDRAW':
        return 'Rút quỹ nhóm';
      case 'BNPL_REPAYMENT':
        return 'Trả nợ Ví trả sau';
      case 'TRANSFER':
      default:
        final name = tx.counterpartyInfo?.name;
        if (name != null && name.trim().isNotEmpty) return name;
        if (bank != null && bank.trim().isNotEmpty) return bank;
        if (tx.note != null && tx.note!.trim().isNotEmpty) return tx.note!;
        return tx.type.toUpperCase() == 'TRANSFER' ? 'Chuyển tiền ví' : tx.type;
    }
  }

  IconData _iconForTransaction(TransactionModel tx) {
    switch (tx.type.toUpperCase()) {
      case 'TOPUP':
        return Icons.south_west_rounded;
      case 'WITHDRAW':
        return Icons.account_balance_rounded;
      case 'TERM_DEPOSIT_OPEN':
      case 'TERM_DEPOSIT_SETTLE':
      case 'TAILOC_DEPOSIT':
      case 'TAILOC_WITHDRAW':
        return Icons.savings_outlined;
      case 'GROUP_CONTRIBUTE':
      case 'GROUP_WITHDRAW':
        return Icons.groups_outlined;
      case 'BNPL_REPAYMENT':
        return Icons.credit_score_outlined;
      case 'TRANSFER':
      default:
        return Icons.north_east_rounded;
    }
  }

  String _typeLabelForTransaction(String type) {
    switch (type.toUpperCase()) {
      case 'TRANSFER':
        return 'Chuyển tiền';
      case 'TOPUP':
        return 'Nạp tiền';
      case 'WITHDRAW':
        return 'Rút tiền';
      case 'TERM_DEPOSIT_OPEN':
        return 'Mở tiết kiệm';
      case 'TERM_DEPOSIT_SETTLE':
        return 'Rút tiết kiệm';
      case 'TAILOC_DEPOSIT':
        return 'Gửi Tài Lộc';
      case 'TAILOC_WITHDRAW':
        return 'Rút Tài Lộc';
      case 'GROUP_CONTRIBUTE':
        return 'Nạp quỹ nhóm';
      case 'GROUP_WITHDRAW':
        return 'Rút quỹ nhóm';
      case 'BNPL_REPAYMENT':
        return 'Trả nợ BNPL';
      default:
        return type;
    }
  }

  String _subtitleForTransaction(TransactionModel tx) {
    final typeLabel = _typeLabelForTransaction(tx.type);
    final timeStr =
        tx.createdAt != null ? DateFormat('HH:mm').format(tx.createdAt!.toLocal()) : '--:--';
    return '$typeLabel · $timeStr';
  }

  String _dateGroupLabel(DateTime? dt) {
    if (dt == null) return 'Khác';
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(local.year, local.month, local.day);
    if (target == today) return 'Hôm nay';
    if (target == yesterday) return 'Hôm qua';
    return DateFormat('dd/MM/yyyy').format(local);
  }

  Future<void> _showStatusFilterSheet() async {
    const options = [
      {'value': 'ALL', 'label': 'Tất cả trạng thái'},
      {'value': 'SUCCESS', 'label': 'Thành công'},
      {'value': 'PENDING', 'label': 'Đang xử lý'},
      {'value': 'FAILED', 'label': 'Thất bại'},
    ];

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surface0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Lọc theo trạng thái',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...options.map((opt) {
              final val = opt['value']!;
              final isSelected = _historyStatusFilter == val;
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                title: Text(
                  opt['label']!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppTheme.textAccent : AppTheme.textPrimary,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle, size: 18, color: AppTheme.fillAccent)
                    : null,
                onTap: () => Navigator.of(ctx).pop(val),
              );
            }),
          ],
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() => _historyStatusFilter = picked);
    }
  }

  Widget _buildTransactionRow({
    required IconData icon,
    required String title,
    required String time,
    required String amountText,
    required bool isPositive,
    bool isPending = false,
    bool isFailed = false,
    String? categoryName,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppTheme.bgAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: AppTheme.textAccent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (categoryName != null && categoryName.isNotEmpty)
                        Container(
                          constraints: const BoxConstraints(maxWidth: 115),
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.bgAccent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textAccent,
                            ),
                          ),
                        ),
                      if (isPending)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.bgWarning,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'Đang xử lý',
                            style: TextStyle(fontSize: 10.5, color: AppTheme.textWarning),
                          ),
                        )
                      else if (isFailed)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.bgDanger,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'Thất bại',
                            style: TextStyle(fontSize: 10.5, color: AppTheme.textDanger),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          time,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              amountText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isPositive ? AppTheme.textSuccess : AppTheme.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 16, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }

  // ================= TAB 2: LỊCH SỬ GIAO DỊCH (Transactions/transaction-history.md) =================
  Widget _buildHistoryTab() {
    final txState = ref.watch(transactionsProvider);
    final chips = ['Tất cả', 'Chuyển', 'Nạp', 'Rút'];
    const chipTypes = [null, 'TRANSFER', 'TOPUP', 'WITHDRAW'];

    final baseList = txState.transactions;
    final targetType = chipTypes[_historyFilterIndex];
    final normalizedQuery = _historySearchQuery.trim().toLowerCase();
    final filtered = baseList.where((tx) {
      if (targetType != null && tx.type.toUpperCase() != targetType) {
        return false;
      }
      if (_historyStatusFilter != 'ALL' && tx.status.toUpperCase() != _historyStatusFilter) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final searchable = [
          _titleForTransaction(tx),
          tx.code,
          tx.note ?? '',
          tx.counterpartyInfo?.name ?? '',
          tx.counterpartyInfo?.bankName ?? '',
          tx.category?.nameVi ?? '',
        ].join(' ').toLowerCase();
        if (!searchable.contains(normalizedQuery)) {
          return false;
        }
      }
      return true;
    }).toList();

    // Group filtered transactions by formatted date preserving chronological order
    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in filtered) {
      final label = _dateGroupLabel(tx.createdAt);
      grouped.putIfAbsent(label, () => []).add(tx);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Lịch sử + filter icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 44),
              const Text(
                'Lịch sử',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.filter_list,
                      size: 21,
                      color: _historyStatusFilter != 'ALL'
                          ? AppTheme.textAccent
                          : AppTheme.textSecondary,
                    ),
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: _showStatusFilterSheet,
                    tooltip: 'Lọc theo trạng thái',
                  ),
                  if (_historyStatusFilter != 'ALL')
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppTheme.fillAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Ô tìm kiếm giao dịch
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.surface2,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderStrong, width: 0.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, size: 18, color: AppTheme.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _historySearchController,
                    onChanged: (value) => setState(() => _historySearchQuery = value),
                    style: const TextStyle(fontSize: 13.5, color: AppTheme.textPrimary),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 9),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      hintText: 'Tìm tên, mã GD, ghi chú...',
                      hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ),
                ),
                if (_historySearchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close, size: 17, color: AppTheme.textSecondary),
                    tooltip: 'Xóa tìm kiếm',
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _historySearchController.clear();
                      setState(() => _historySearchQuery = '');
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 8),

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
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 36),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        alignment: Alignment.center,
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
                            fontSize: 12.5,
                            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                            color: isSelected ? AppTheme.onAccent : AppTheme.textPrimary,
                          ),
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
              child: txState.isLoading && filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: SingleChildScrollView(
                        child: SkeletonListCard(itemCount: 4),
                      ),
                    )
                  : filtered.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 60),
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 40,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 10),
                            const Center(
                              child: Text(
                                'Không có giao dịch phù hợp với bộ lọc',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ),
                            if (_historyFilterIndex != 0 ||
                                _historyStatusFilter != 'ALL' ||
                                _historySearchQuery.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Center(
                                child: TextButton(
                                  onPressed: () {
                                    _historySearchController.clear();
                                    setState(() {
                                      _historyFilterIndex = 0;
                                      _historyStatusFilter = 'ALL';
                                      _historySearchQuery = '';
                                    });
                                  },
                                  child: const Text(
                                    'Xóa bộ lọc',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textAccent),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        )
                      : ListView(
                          children: grouped.entries.expand((group) {
                            return [
                              Padding(
                                padding: const EdgeInsets.only(top: 4, bottom: 4),
                                child: Text(
                                  group.key,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                              ...group.value.map((tx) {
                                final isReceived = tx.isIncome;
                                return _buildTransactionRow(
                                  icon: _iconForTransaction(tx),
                                  title: _titleForTransaction(tx),
                                  time: _subtitleForTransaction(tx),
                                  amountText:
                                      '${isReceived ? "+" : "-"}${_formatCurrency(tx.amount)}',
                                  isPositive: isReceived,
                                  isPending: tx.status.toUpperCase() == 'PENDING',
                                  isFailed: tx.status.toUpperCase() == 'FAILED',
                                  categoryName: tx.category?.nameVi,
                                  onTap: () => _openTransactionDetail(tx),
                                );
                              }),
                              const SizedBox(height: 10),
                            ];
                          }).toList(),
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
    final isVerified = user?.ekycStatus.toUpperCase() == 'VERIFIED';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Thông tin cá nhân (bấm vào avatar/header mở trang Thông tin tài khoản)
          InkWell(
            onTap: () => Navigator.pushNamed(context, '/account-info'),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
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
                      color: isVerified ? AppTheme.bgSuccess : AppTheme.bgWarning,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      isVerified ? 'Đã eKYC' : 'Chưa eKYC',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isVerified ? AppTheme.textSuccess : AppTheme.textWarning,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textMuted),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Mục nhỏ tóm tắt Thông tin tài khoản
          InkWell(
            onTap: () => Navigator.pushNamed(context, '/account-info'),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surface1,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Thông tin tài khoản',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Chi tiết',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textAccent,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, size: 14, color: AppTheme.textAccent),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Email',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                      Flexible(
                        child: Text(
                          (user?.email != null && user!.email!.isNotEmpty)
                              ? user.email!
                              : 'Chưa cập nhật',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Mã PIN giao dịch',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                      Text(
                        (user?.hasPin ?? false) ? 'Đã thiết lập' : 'Chưa thiết lập',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: (user?.hasPin ?? false)
                              ? AppTheme.textSuccess
                              : AppTheme.textWarning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Trạng thái',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                      Text(
                        (user?.status.toUpperCase() == 'ACTIVE') ? 'Đang hoạt động' : (user?.status ?? '--'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Card Liên kết ngân hàng
          _buildMenuRow(
            icon: Icons.account_balance,
            title: 'Ngân hàng liên kết',
            subtitle: 'Quản lý thẻ & tài khoản ngân hàng',
            onTap: () => _openRouteAndRefresh('/banks'),
          ),

          // Card Định danh eKYC
          _buildMenuRow(
            icon: Icons.verified_user_outlined,
            title: 'Định danh điện tử (eKYC)',
            subtitle: 'Xác thực CCCD để nâng hạn mức giao dịch',
            onTap: () => _openRouteAndRefresh('/ekyc'),
          ),

          // Card Hạn mức chi tiêu
          _buildMenuRow(
            icon: Icons.tune,
            title: 'Thiết lập hạn mức chi tiêu',
            subtitle: 'Cài đặt cảnh báo khi chi tiêu vượt ngưỡng',
            onTap: () => _openRouteAndRefresh('/expense/limits'),
          ),

          // Card Quản lý nợ BNPL
          _buildMenuRow(
            icon: Icons.credit_score,
            title: 'Ví trả sau (BNPL)',
            subtitle: 'Hạn mức và lịch thanh toán hóa đơn',
            onTap: () => _openRouteAndRefresh('/bnpl'),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppTheme.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppTheme.border, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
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
          title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
          trailing: const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
          onTap: onTap,
        ),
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
      onTap: () {
        setState(() => _currentTabIndex = index);
        if (index == 0) {
          _refreshHomeData();
        } else if (index == 1) {
          ref.read(transactionsProvider.notifier).fetchTransactions();
        } else if (index == 2) {
          ref.invalidate(expenseStatsProvider);
          ref.read(transactionsProvider.notifier).fetchTransactions();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : unselectedIcon,
              size: 22,
              color: isSelected ? AppTheme.textAccent : AppTheme.textMuted,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? AppTheme.textAccent : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
