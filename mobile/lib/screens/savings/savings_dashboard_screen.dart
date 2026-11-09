import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/tailoc_account.dart';
import '../../models/term_deposit.dart';
import '../../providers/savings_provider.dart';
import 'open_term_deposit_screen.dart';
import 'tailoc_deposit_withdraw_sheet.dart';
import 'term_deposit_detail_screen.dart';

class SavingsDashboardScreen extends ConsumerStatefulWidget {
  const SavingsDashboardScreen({super.key});

  @override
  ConsumerState<SavingsDashboardScreen> createState() => _SavingsDashboardScreenState();
}

class _SavingsDashboardScreenState extends ConsumerState<SavingsDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiết kiệm & Sinh lời'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.amber,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Tiết kiệm kỳ hạn', icon: Icon(Icons.account_balance)),
            Tab(text: 'Ví Tài Lộc', icon: Icon(Icons.savings)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTermDepositTab(),
          _buildTailocTab(),
        ],
      ),
    );
  }

  Widget _buildTermDepositTab() {
    final depositsAsync = ref.watch(termDepositsProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(termDepositsProvider.future),
      child: depositsAsync.when(
        data: (deposits) {
          final activeDeposits = deposits.where((d) => d.isActive).toList();
          final totalPrincipal = activeDeposits.fold<int>(0, (sum, d) => sum + d.principalRemaining);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng tiền gửi kỳ hạn',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currencyFormat.format(totalPrincipal),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${activeDeposits.length} sổ tiết kiệm đang hoạt động',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action button to open term deposit
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OpenTermDepositScreen()),
                  );
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Mở sổ tiết kiệm mới'),
              ),
              const SizedBox(height: 24),

              const Text(
                'Danh sách sổ tiết kiệm',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              if (deposits.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text(
                        'Bạn chưa có sổ tiết kiệm nào',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              else
                ...deposits.map((deposit) => _buildDepositCard(deposit)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Lỗi: $err'),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.refresh(termDepositsProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepositCard(TermDepositModel deposit) {
    Color statusColor;
    if (deposit.isClosed) {
      statusColor = Colors.grey;
    } else if (deposit.displayStatus == 'Đến hạn') {
      statusColor = AppTheme.successColor;
    } else {
      statusColor = AppTheme.primaryColor;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TermDepositDetailScreen(depositId: deposit.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kỳ hạn ${deposit.termDays} ngày',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      deposit.displayStatus,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gốc gửi', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                        _currencyFormat.format(deposit.principalRemaining),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Lãi suất', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                        '${(deposit.annualRate * 100).toStringAsFixed(2)}%/năm',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor, fontSize: 15),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đáo hạn: ${deposit.maturityDate}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  Text(
                    'Lãi dự tính: ${_currencyFormat.format(deposit.expectedInterest)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTailocTab() {
    final tailocAsync = ref.watch(tailocOverviewProvider);
    final historyAsync = ref.watch(tailocInterestHistoryProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.refresh(tailocOverviewProvider);
        ref.refresh(tailocInterestHistoryProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tai Loc Card
          tailocAsync.when(
            data: (tailoc) => _buildTailocOverviewCard(tailoc),
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
            error: (err, _) => Text('Lỗi: $err'),
          ),
          const SizedBox(height: 16),

          // Action Buttons: Deposit / Withdraw
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openTailocSheet(isDeposit: true),
                  icon: const Icon(Icons.arrow_downward),
                  label: const Text('Nạp tiền'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openTailocSheet(isDeposit: false),
                  icon: const Icon(Icons.arrow_upward),
                  label: const Text('Rút tiền'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    side: const BorderSide(color: AppTheme.primaryColor),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            'Lịch sử sinh lời hàng ngày',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          historyAsync.when(
            data: (history) {
              if (history.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Text(
                    'Chưa có dữ liệu sinh lời. Tiền gửi sẽ sinh lãi vào 00:15 mỗi ngày!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                );
              }
              return Column(
                children: history.map((rec) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: rec.isCredited ? Colors.green.shade100 : Colors.amber.shade100,
                        child: Icon(
                          rec.isCredited ? Icons.check_circle : Icons.schedule,
                          color: rec.isCredited ? Colors.green : Colors.amber.shade800,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        '+${_currencyFormat.format(rec.interest.toInt())}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor),
                      ),
                      subtitle: Text('Số dư: ${_currencyFormat.format(rec.eligibleBalance)} • Ngày: ${rec.accrualDate}'),
                      trailing: Text(
                        rec.isCredited ? 'Đã chi trả' : 'Tích lũy',
                        style: TextStyle(
                          fontSize: 12,
                          color: rec.isCredited ? Colors.green : Colors.amber.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
            error: (err, _) => Text('Lỗi: $err'),
          ),
        ],
      ),
    );
  }

  Widget _buildTailocOverviewCard(TailocAccountModel tailoc) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE65100), Color(0xFFFF9800)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Số dư Ví Tài Lộc', style: TextStyle(color: Colors.white70, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Lãi ${tailoc.ratePercentString}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currencyFormat.format(tailoc.balance),
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const Divider(color: Colors.white24, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Lãi tích lũy chưa chi', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    _currencyFormat.format(tailoc.accruedInterestUncredited.toInt()),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Tổng lãi đã nhận', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    _currencyFormat.format(tailoc.totalInterestCredited.toInt()),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openTailocSheet({required bool isDeposit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TailocDepositWithdrawSheet(isDeposit: isDeposit),
    );
  }
}
