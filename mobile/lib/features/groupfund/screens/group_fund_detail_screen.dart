import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_formatter.dart';
import '../../../widgets/mockup_widgets.dart';
import '../../../widgets/skeleton_widgets.dart';
import '../models/group_activity_model.dart';
import '../models/group_fund_model.dart';
import '../models/group_member_model.dart';
import '../providers/group_fund_provider.dart';
import 'contribute_fund_sheet.dart';
import 'withdraw_fund_sheet.dart';

class GroupFundDetailScreen extends ConsumerStatefulWidget {
  final String fundId;
  final GroupFundModel? fundModel;

  const GroupFundDetailScreen({
    super.key,
    required this.fundId,
    this.fundModel,
  });

  @override
  ConsumerState<GroupFundDetailScreen> createState() => _GroupFundDetailScreenState();
}

class _GroupFundDetailScreenState extends ConsumerState<GroupFundDetailScreen> {
  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  String _extractError(Object err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] is Map && data['error']['message'] != null) {
        return data['error']['message'].toString();
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return err.toString().replaceAll('Exception:', '').trim();
  }

  void _openContribute(GroupFundModel fund) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ContributeFundSheet(fund: fund),
    );
  }

  void _openWithdraw(GroupFundModel fund) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => WithdrawFundSheet(fund: fund),
    );
  }

  Future<void> _showInviteDialog(GroupFundModel fund) async {
    final controller = TextEditingController();
    final phone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Mời thành viên', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            hintText: 'Nhập số điện thoại (VD: 0909000002)',
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Gửi lời mời'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (phone == null || phone.isEmpty || !mounted) return;
    try {
      await ref.read(groupFundActionNotifierProvider.notifier).inviteMember(fund.id, phone);
      if (!mounted) return;
      AppFeedback.showSuccess(context, 'Đã gửi lời mời tới $phone');
    } catch (e) {
      if (!mounted) return;
      AppFeedback.showError(context, _extractError(e));
    }
  }

  Future<void> _confirmDissolve(GroupFundModel fund) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Giải tán quỹ nhóm', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: Text(
          fund.balance > 0
              ? 'Quỹ hiện còn ${currencyFormatter.format(fund.balance)}đ. Cần rút hết số dư về 0đ trước khi giải tán.'
              : 'Bạn có chắc chắn muốn giải tán quỹ "${fund.name}" không?',
          style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.bgDanger,
              foregroundColor: AppTheme.textDanger,
              elevation: 0,
            ),
            child: const Text('Giải tán'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await ref.read(groupFundActionNotifierProvider.notifier).dissolveFund(fund.id);
      if (!mounted) return;
      AppFeedback.showSuccess(context, 'Đã giải tán quỹ nhóm thành công');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppFeedback.showError(context, _extractError(e));
    }
  }

  Future<void> _confirmLeave(GroupFundModel fund) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Rời khỏi quỹ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: Text(
          'Bạn có chắc chắn muốn rời khỏi quỹ "${fund.name}" không?',
          style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rời quỹ'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await ref.read(groupFundActionNotifierProvider.notifier).leaveFund(fund.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppFeedback.showError(context, _extractError(e));
    }
  }

  void _showFundActionsMenu(GroupFundModel fund) {
    final isActive = fund.status == 'ACTIVE';
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quản lý quỹ · ${fund.groupCode}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (fund.isLeader && isActive) ...[
                MockupListRow(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Mời thành viên',
                  subtitle: 'Gửi lời mời tham gia quỹ qua số điện thoại',
                  onTap: () {
                    Navigator.pop(ctx);
                    _showInviteDialog(fund);
                  },
                ),
                MockupListRow(
                  icon: Icons.delete_outline,
                  title: 'Giải tán quỹ',
                  subtitle: 'Chỉ giải tán được khi số dư quỹ bằng 0đ',
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDissolve(fund);
                  },
                ),
              ] else if (!fund.isLeader && isActive) ...[
                MockupListRow(
                  icon: Icons.exit_to_app_rounded,
                  title: 'Rời khỏi quỹ',
                  subtitle: 'Ngừng tham gia quỹ nhóm này',
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmLeave(fund);
                  },
                ),
              ] else ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Quỹ đã ngừng hoạt động.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fundAsync = ref.watch(groupFundDetailProvider(widget.fundId));
    final activitiesAsync = ref.watch(groupFundActivitiesProvider(widget.fundId));
    final fund = fundAsync.valueOrNull ?? widget.fundModel;

    if (fund == null) {
      return Scaffold(
        backgroundColor: AppTheme.surface2,
        appBar: MockupHeader(
          title: 'Chi tiết quỹ nhóm',
          onBack: () => Navigator.of(context).pop(),
        ),
        body: fundAsync.hasError
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Không thể tải thông tin quỹ nhóm.',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.textDanger),
                      ),
                      const SizedBox(height: 10),
                      MockupSecondaryButton(
                        label: 'Thử lại',
                        onPressed: () => ref.invalidate(groupFundDetailProvider(widget.fundId)),
                      ),
                    ],
                  ),
                ),
              )
            : const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SkeletonHeroCard(),
                    SizedBox(height: 12),
                    SkeletonCard(height: 110),
                  ],
                ),
              ),
      );
    }

    final target = fund.targetAmount ?? 0;
    final progress = target > 0 ? (fund.balance / target).clamp(0.0, 1.0) : 0.0;
    final pctText = '${(progress * 100).toStringAsFixed(0)}%';
    final isActive = fund.status == 'ACTIVE';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: fund.name,
        onBack: () => Navigator.of(context).pop(),
        rightAction: MockupDotsAction(onTap: () => _showFundActionsMenu(fund)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(groupFundDetailProvider(widget.fundId));
            ref.invalidate(groupFundActivitiesProvider(widget.fundId));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero card (.hero)
                MockupHeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Số dư quỹ',
                            style: TextStyle(fontSize: 13, color: AppTheme.onAccent),
                          ),
                          Text(
                            fund.groupCode,
                            style: const TextStyle(fontSize: 12, color: AppTheme.onAccentMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFormatter.vnd(fund.balance),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onAccent,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (target > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Mục tiêu: $pctText của ${AppFormatter.vnd(target)}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.onAccentMuted),
                        ),
                        const SizedBox(height: 6),
                        MockupProgressBar(
                          progress: progress,
                          color: Colors.white,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isActive ? () => _openContribute(fund) : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.fillAccent,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Nạp quỹ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: (fund.isLeader && isActive) ? () => _openWithdraw(fund) : null,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                disabledForegroundColor: Colors.white38,
                                side: BorderSide(
                                  color: (fund.isLeader && isActive)
                                      ? AppTheme.onAccentMuted
                                      : Colors.white24,
                                  width: 0.8,
                                ),
                                minimumSize: const Size(0, 42),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Rút quỹ', style: TextStyle(fontSize: 13.5)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),
                const Text(
                  'Rút quỹ chỉ dành cho trưởng nhóm',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),

                const SizedBox(height: 14),

                // Section: Thành viên
                MockupSectionTitle(
                  title: 'Thành viên (${fund.members.isNotEmpty ? fund.members.length : fund.memberCount})',
                  trailing: (fund.isLeader && isActive)
                      ? InkWell(
                          onTap: () => _showInviteDialog(fund),
                          child: const Text(
                            '+ Mời thêm',
                            style: TextStyle(fontSize: 11, color: AppTheme.textAccent, fontWeight: FontWeight.w500),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 4),
                if (fund.members.isEmpty)
                  MockupCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Text(
                      'Trưởng nhóm: ${fund.leaderName}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                    ),
                  )
                else
                  ...fund.members.map((m) => _buildMemberRow(m)),

                const SizedBox(height: 14),

                // Section: Hoạt động gần đây
                const MockupSectionTitle(title: 'Hoạt động gần đây'),
                const SizedBox(height: 4),
                activitiesAsync.when(
                  data: (activities) {
                    if (activities.isEmpty) {
                      return const MockupCard(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        child: Text(
                          'Chưa có hoạt động nào trong quỹ này',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      );
                    }
                    return Column(
                      children: List.generate(activities.length, (i) {
                        final act = activities[i];
                        return _buildRealActivityRow(act, isLast: i == activities.length - 1);
                      }),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (_, __) => MockupCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Không tải được hoạt động quỹ',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(groupFundActivitiesProvider(widget.fundId)),
                          child: const Text('Thử lại', style: TextStyle(fontSize: 11.5)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberRow(GroupMemberModel member) {
    final isLeader = member.role.toUpperCase() == 'LEADER';
    return MockupListRow(
      icon: isLeader ? Icons.star_outline_rounded : Icons.person_outline,
      title: member.fullName.isNotEmpty ? member.fullName : member.phone,
      subtitle: member.phone,
      trailing: MockupStatusPill(
        text: isLeader ? 'Trưởng nhóm' : 'Thành viên',
        type: isLeader ? MockupPillType.accent : MockupPillType.ok,
      ),
    );
  }

  Widget _buildRealActivityRow(GroupActivityModel act, {bool isLast = false}) {
    final type = act.eventType.toUpperCase();
    IconData icon = Icons.info_outline;
    String title = '${act.actorName} cập nhật quỹ';
    String amountText = '';
    bool isPositive = true;

    switch (type) {
      case 'CONTRIBUTE':
      case 'CONTRIBUTION':
        icon = Icons.south_west_rounded;
        title = '${act.actorName} nạp quỹ';
        isPositive = true;
        if (act.amount != null) amountText = '+${currencyFormatter.format(act.amount)}đ';
        break;
      case 'WITHDRAW':
      case 'WITHDRAWAL':
        icon = Icons.north_east_rounded;
        title = '${act.actorName} rút quỹ';
        isPositive = false;
        if (act.amount != null) amountText = '-${currencyFormatter.format(act.amount)}đ';
        break;
      case 'CREATED':
        icon = Icons.add_circle_outline;
        title = '${act.actorName} tạo quỹ';
        break;
      case 'MEMBER_JOINED':
        icon = Icons.person_add_outlined;
        title = '${act.actorName} tham gia quỹ';
        break;
      case 'MEMBER_INVITED':
        icon = Icons.mail_outline;
        title = '${act.actorName} mời ${act.targetName ?? "thành viên"}';
        break;
      case 'MEMBER_REMOVED':
        icon = Icons.person_remove_outlined;
        title = '${act.actorName} xóa ${act.targetName ?? "thành viên"}';
        break;
      case 'MEMBER_LEFT':
        icon = Icons.exit_to_app_rounded;
        title = '${act.actorName} rời quỹ';
        break;
      case 'DISSOLVED':
        icon = Icons.cancel_outlined;
        title = '${act.actorName} giải tán quỹ';
        break;
    }

    final timeText = DateFormat('dd/MM HH:mm').format(act.createdAt.toLocal());
    return _buildActivityRow(
      icon: icon,
      title: title,
      time: timeText,
      amountText: amountText,
      isPositive: isPositive,
      isLast: isLast,
    );
  }

  Widget _buildActivityRow({
    required IconData icon,
    required String title,
    required String time,
    required String amountText,
    required bool isPositive,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isLast ? Colors.transparent : AppTheme.border, width: 0.5)),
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
                ),
                Text(
                  time,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          if (amountText.isNotEmpty)
            Text(
              amountText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isPositive ? AppTheme.textSuccess : AppTheme.textDanger,
              ),
            ),
        ],
      ),
    );
  }
}
