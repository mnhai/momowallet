import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/mockup_widgets.dart';
import '../models/group_invitation_model.dart';
import '../providers/group_fund_provider.dart';
import 'create_group_fund_screen.dart';
import 'group_fund_detail_screen.dart';
import 'pending_invitations_screen.dart';

class GroupFundDashboardScreen extends ConsumerStatefulWidget {
  const GroupFundDashboardScreen({super.key});

  @override
  ConsumerState<GroupFundDashboardScreen> createState() => _GroupFundDashboardScreenState();
}

class _GroupFundDashboardScreenState extends ConsumerState<GroupFundDashboardScreen> {
  String? _processingInvitationId;
  final NumberFormat _currencyFormatter = NumberFormat('#,###', 'vi_VN');

  Future<void> _handleRespondInvitation(GroupInvitationModel inv, bool accept) async {
    if (_processingInvitationId != null) return;
    setState(() => _processingInvitationId = inv.id);

    try {
      await ref.read(groupFundActionNotifierProvider.notifier).respondInvitation(
            inv.id,
            accept,
            fundId: inv.fundId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              accept
                  ? 'Đã tham gia nhóm ${inv.fundName}!'
                  : 'Đã từ chối lời mời tham gia ${inv.fundName}',
            ),
            backgroundColor: accept ? AppTheme.textSuccess : null,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Không thể xử lý lời mời: ${e.toString().replaceAll('Exception:', '').trim()}',
            ),
            backgroundColor: AppTheme.textDanger,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _processingInvitationId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myFundsAsync = ref.watch(myGroupFundsProvider);
    final invitationsAsync = ref.watch(pendingInvitationsProvider);
    final pendingInvitations = invitationsAsync.valueOrNull ?? const <GroupInvitationModel>[];

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Quỹ nhóm',
        onBack: () => Navigator.of(context).pop(),
        rightAction: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateGroupFundScreen()),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: const Padding(
            padding: EdgeInsets.all(4.0),
            child: Icon(Icons.add, size: 20, color: AppTheme.textSecondary),
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myGroupFundsProvider);
            ref.invalidate(pendingInvitationsProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Khu vực Lời mời tham gia (chỉ hiển thị khi có lời mời thật từ backend)
                if (pendingInvitations.isNotEmpty) ...[
                  MockupSectionTitle(
                    title: 'Lời mời tham gia (${pendingInvitations.length})',
                  ),
                  const SizedBox(height: 4),
                  ...pendingInvitations.map((inv) {
                    final isBusy = _processingInvitationId == inv.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: MockupCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    inv.fundName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                if (inv.groupCode.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  MockupStatusPill(
                                    text: inv.groupCode,
                                    type: MockupPillType.accent,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Lời mời từ ${inv.inviterName}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: MockupSecondaryButton(
                                    label: 'Từ chối',
                                    onPressed: _processingInvitationId != null
                                        ? null
                                        : () => _handleRespondInvitation(inv, false),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: MockupPrimaryButton(
                                    label: 'Đồng ý',
                                    isLoading: isBusy,
                                    onPressed: _processingInvitationId != null
                                        ? null
                                        : () => _handleRespondInvitation(inv, true),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                ],

                // Section: Nhóm của tôi
                const MockupSectionTitle(title: 'Nhóm của tôi'),
                const SizedBox(height: 4),

                myFundsAsync.when(
                  data: (funds) {
                    if (funds.isEmpty) {
                      return MockupCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.groups_outlined,
                              size: 32,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Bạn chưa tham gia quỹ nhóm nào',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tạo quỹ nhóm mới hoặc chờ lời mời từ bạn bè để cùng quản lý chi tiêu chung.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            MockupPrimaryButton(
                              label: 'Tạo quỹ nhóm mới',
                              icon: Icons.add,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const CreateGroupFundScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: funds.map((f) {
                        return MockupListRow(
                          icon: Icons.groups_outlined,
                          title: f.name,
                          subtitle:
                              '${f.isLeader ? "Trưởng nhóm" : "Thành viên"} · ${f.memberCount} người',
                          trailing: Text(
                            '${_currencyFormatter.format(f.balance)} đ',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GroupFundDetailScreen(
                                  fundId: f.id,
                                  fundModel: f,
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (_, __) => MockupCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text(
                          'Không thể tải danh sách quỹ nhóm.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textDanger),
                        ),
                        const SizedBox(height: 8),
                        MockupSecondaryButton(
                          label: 'Thử lại',
                          onPressed: () => ref.invalidate(myGroupFundsProvider),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Secondary CTA: Xem tất cả lời mời (mở PendingInvitationsScreen thật)
                MockupSecondaryButton(
                  label: pendingInvitations.isNotEmpty
                      ? 'Xem tất cả lời mời (${pendingInvitations.length})'
                      : 'Xem lời mời tham gia',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PendingInvitationsScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
