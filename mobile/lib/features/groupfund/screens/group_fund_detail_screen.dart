import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/group_activity_model.dart';
import '../models/group_fund_model.dart';
import '../models/group_member_model.dart';
import '../providers/group_fund_provider.dart';
import 'contribute_fund_sheet.dart';
import 'withdraw_fund_sheet.dart';

class GroupFundDetailScreen extends ConsumerStatefulWidget {
  final String fundId;

  const GroupFundDetailScreen({super.key, required this.fundId});

  @override
  ConsumerState<GroupFundDetailScreen> createState() => _GroupFundDetailScreenState();
}

class _GroupFundDetailScreenState extends ConsumerState<GroupFundDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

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

  void _openContributeSheet(GroupFundModel fund) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ContributeFundSheet(fund: fund),
    );
  }

  void _openWithdrawSheet(GroupFundModel fund) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => WithdrawFundSheet(fund: fund),
    );
  }

  Future<void> _showInviteDialog(GroupFundModel fund) async {
    final phoneController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mời thành viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Nhập số điện thoại người dùng đã đăng ký ví để gửi lời mời tham gia quỹ:'),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final phone = phoneController.text.trim();
              if (phone.isEmpty) return;
              Navigator.pop(ctx);
              try {
                await ref.read(groupFundActionNotifierProvider.notifier).inviteMember(fund.id, phone);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Đã gửi lời mời đến $phone!'), backgroundColor: Colors.green),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi gửi lời mời: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Gửi lời mời'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLeaveFund(GroupFundModel fund) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rời quỹ nhóm'),
        content: Text('Bạn có chắc chắn muốn rời khỏi quỹ "${fund.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Rời quỹ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(groupFundActionNotifierProvider.notifier).leaveFund(fund.id);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bạn đã rời quỹ nhóm.'), backgroundColor: Colors.blue),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _confirmDissolveFund(GroupFundModel fund) async {
    if (fund.balance > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Quy tắc BR-23: Quỹ còn ${_currencyFormat.format(fund.balance)}. Vui lòng rút hết số dư về Ví chính trước khi giải tán!',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Giải tán quỹ nhóm'),
        content: const Text(
          'Hành động này sẽ giải tán quỹ nhóm và đóng tài khoản quỹ vĩnh viễn. Bạn có chắc chắn muốn giải tán?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Giải tán quỹ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(groupFundActionNotifierProvider.notifier).dissolveFund(fund.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Quỹ nhóm đã được giải tán thành công!'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _confirmRemoveMember(GroupFundModel fund, GroupMemberModel member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa thành viên'),
        content: Text('Xác nhận xóa thành viên "${member.fullName}" khỏi quỹ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(groupFundActionNotifierProvider.notifier).removeMember(fund.id, member.userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã xóa ${member.fullName} khỏi quỹ.'), backgroundColor: Colors.blue),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fundAsync = ref.watch(groupFundDetailProvider(widget.fundId));
    final activitiesAsync = ref.watch(groupFundActivitiesProvider(widget.fundId));

    return fundAsync.when(
      data: (fund) {
        final isDissolved = fund.status == 'DISSOLVED';
        final isLeader = fund.isLeader;

        return Scaffold(
          appBar: AppBar(
            title: Text(fund.name),
            actions: [
              if (!isDissolved && isLeader)
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'invite') _showInviteDialog(fund);
                    if (val == 'dissolve') _confirmDissolveFund(fund);
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'invite',
                      child: Row(
                        children: [
                          Icon(Icons.person_add_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Mời thành viên'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'dissolve',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 20, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Giải tán quỹ', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              if (!isDissolved && !isLeader && fund.isMember)
                IconButton(
                  icon: const Icon(Icons.exit_to_app),
                  tooltip: 'Rời quỹ',
                  onPressed: () => _confirmLeaveFund(fund),
                ),
            ],
          ),
          body: Column(
            children: [
              _buildFundOverviewCard(fund),
              TabBar(
                controller: _tabController,
                tabs: [
                  Tab(text: 'Thành viên (${fund.members.length})'),
                  const Tab(text: 'Lịch sử hoạt động'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMembersTab(fund),
                    _buildActivitiesTab(activitiesAsync),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDissolved
              ? Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey[200],
                  child: const Text(
                    'Quỹ nhóm này đã giải tán',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                )
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        if (isLeader) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openWithdrawSheet(fund),
                              icon: const Icon(Icons.arrow_upward),
                              label: const Text('Rút tiền'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange[800],
                                side: BorderSide(color: Colors.orange[800]!),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openContributeSheet(fund),
                            icon: const Icon(Icons.arrow_downward),
                            label: const Text('Nạp tiền'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Lỗi tải quỹ nhóm: $err')),
      ),
    );
  }

  Widget _buildFundOverviewCard(GroupFundModel fund) {
    final target = fund.targetAmount;
    final progress = target != null && target > 0 ? (fund.balance / target).clamp(0.0, 1.0) : null;

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Số dư quỹ nhóm',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: fund.status == 'ACTIVE' ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    fund.status == 'ACTIVE' ? 'ĐANG HOẠT ĐỘNG' : 'ĐÃ GIẢI TÁN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: fund.status == 'ACTIVE' ? Colors.green[800] : Colors.red[800],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _currencyFormat.format(fund.balance),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            if (target != null && target > 0) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mục tiêu: ${_currencyFormat.format(target)}',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                  Text(
                    '${(progress! * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blue),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.grey[200],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.qr_code, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Mã quỹ: ${fund.groupCode}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                ),
                const Spacer(),
                Icon(Icons.shield_outlined, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Trưởng nhóm: ${fund.leaderName}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersTab(GroupFundModel fund) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: fund.members.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final m = fund.members[index];
        final isLeaderRole = m.role == 'LEADER';

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isLeaderRole ? Colors.orange[100] : Colors.blue[100],
            child: Icon(
              isLeaderRole ? Icons.star : Icons.person,
              color: isLeaderRole ? Colors.orange[800] : Colors.blue[700],
            ),
          ),
          title: Text(
            m.fullName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(m.phone),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isLeaderRole ? Colors.orange.withOpacity(0.15) : Colors.grey.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isLeaderRole ? 'TRƯỞNG NHÓM' : 'THÀNH VIÊN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isLeaderRole ? Colors.orange[900] : Colors.grey[800],
                  ),
                ),
              ),
              if (fund.isLeader && !isLeaderRole && fund.status == 'ACTIVE')
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                  tooltip: 'Xóa thành viên',
                  onPressed: () => _confirmRemoveMember(fund, m),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActivitiesTab(AsyncValue<List<GroupActivityModel>> activitiesAsync) {
    return activitiesAsync.when(
      data: (activities) {
        if (activities.isEmpty) {
          return const Center(
            child: Text('Chưa có hoạt động nào trong quỹ', style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: activities.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final ev = activities[index];
            return _buildActivityItem(ev);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Lỗi: $err')),
    );
  }

  Widget _buildActivityItem(GroupActivityModel ev) {
    IconData icon;
    Color color;
    String title;

    switch (ev.eventType) {
      case 'FUND_TOPUP':
        icon = Icons.arrow_downward;
        color = Colors.green;
        title = '${ev.actorName} đã đóng góp';
        break;
      case 'FUND_WITHDRAW':
        icon = Icons.arrow_upward;
        color = Colors.orange;
        title = '${ev.actorName} đã rút tiền';
        break;
      case 'MEMBER_JOINED':
        icon = Icons.person_add;
        color = Colors.blue;
        title = '${ev.actorName} đã tham gia quỹ';
        break;
      case 'MEMBER_LEFT':
        icon = Icons.exit_to_app;
        color = Colors.grey;
        title = '${ev.actorName} đã rời quỹ';
        break;
      case 'MEMBER_REMOVED':
        icon = Icons.person_remove;
        color = Colors.red;
        title = '${ev.actorName} đã xóa ${ev.targetName ?? "thành viên"}';
        break;
      case 'MEMBER_INVITED':
        icon = Icons.mail_outline;
        color = Colors.purple;
        title = '${ev.actorName} đã mời thành viên mới';
        break;
      case 'DISSOLVED':
        icon = Icons.cancel;
        color = Colors.red;
        title = 'Quỹ nhóm đã giải tán';
        break;
      default:
        icon = Icons.info_outline;
        color = Colors.blueGrey;
        title = ev.meta ?? ev.eventType;
    }

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ev.meta != null && ev.meta!.isNotEmpty)
            Text(ev.meta!, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
          Text(_dateFormat.format(ev.createdAt), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
        ],
      ),
      trailing: ev.amount != null
          ? Text(
              _currencyFormat.format(ev.amount),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: ev.eventType == 'FUND_TOPUP' ? Colors.green : Colors.orange[800],
              ),
            )
          : null,
    );
  }
}
