import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_formatter.dart';
import '../models/notification_item.dart';
import '../providers/notification_provider.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends ConsumerState<NotificationCenterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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

  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
    }
  }

  String _displayTitle(NotificationItem item) {
    final trimmed = item.title.trim();
    final lowerTitle = trimmed.toLowerCase();
    final lowerBody = item.body.toLowerCase();

    if (trimmed.isEmpty ||
        lowerTitle == 'biến động số dư' ||
        item.type.toUpperCase() == 'TRANSACTION') {
      if (lowerBody.contains('top') || lowerBody.contains('nạp tiền')) {
        return 'Nạp tiền thành công';
      }
      if (lowerBody.contains('wth') || lowerBody.contains('rút tiền')) {
        return 'Rút tiền về ngân hàng';
      }
      if (lowerBody.contains('stl') ||
          lowerBody.contains('tất toán') ||
          lowerBody.contains('tiết kiệm')) {
        return 'Rút / tất toán tiết kiệm';
      }
      if (lowerBody.contains('trf') || lowerBody.contains('chuyển tiền')) {
        return item.body.contains('+')
            ? 'Nhận tiền thành công'
            : 'Chuyển tiền thành công';
      }
      if (lowerBody.contains('bnpl')) {
        return 'Giao dịch Ví trả sau';
      }
      if (lowerBody.contains('fnd') || lowerBody.contains('quỹ')) {
        return 'Giao dịch Quỹ nhóm';
      }
      return trimmed.isNotEmpty ? trimmed : 'Biến động số dư';
    }

    if (item.type.toUpperCase() == 'BNPL_OVERDUE_DAILY' && trimmed.isEmpty) {
      return 'Cảnh báo nợ Ví trả sau quá hạn';
    }
    if ((item.type.toUpperCase() == 'BNPL_REMINDER_D3' ||
            item.type.toUpperCase() == 'BNPL_REMINDER_D0') &&
        trimmed.isEmpty) {
      return 'Nhắc lịch trả Ví trả sau';
    }
    return trimmed;
  }

  IconData _getNotificationIconForItem(NotificationItem item) {
    final lowerBody = item.body.toLowerCase();
    if (item.type.toUpperCase() == 'TRANSACTION' ||
        item.title.trim().toLowerCase() == 'biến động số dư') {
      if (lowerBody.contains('top') || lowerBody.contains('nạp tiền')) {
        return Icons.add_circle_outline_rounded;
      }
      if (lowerBody.contains('wth') || lowerBody.contains('rút tiền')) {
        return Icons.account_balance_outlined;
      }
      if (lowerBody.contains('stl') ||
          lowerBody.contains('tất toán') ||
          lowerBody.contains('tiết kiệm')) {
        return Icons.savings_outlined;
      }
      if (lowerBody.contains('trf') || lowerBody.contains('chuyển tiền')) {
        return item.body.contains('+')
            ? Icons.south_west_rounded
            : Icons.north_east_rounded;
      }
    }
    switch (item.type) {
      case 'TRANSACTION':
        return Icons.account_balance_wallet_outlined;
      case 'BNPL_REMINDER_D3':
      case 'BNPL_REMINDER_D0':
        return Icons.calendar_month_outlined;
      case 'BNPL_OVERDUE_DAILY':
      case 'BNPL_STATUS':
        return Icons.credit_card_outlined;
      case 'SPENDING_LIMIT_80':
      case 'SPENDING_LIMIT_100':
        return Icons.pie_chart_outline;
      case 'GROUP_INVITE':
      case 'GROUP_EVENT':
        return Icons.groups_outlined;
      case 'SECURITY':
        return Icons.security_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'TRANSACTION':
        return Colors.green;
      case 'BNPL_REMINDER_D3':
      case 'BNPL_REMINDER_D0':
        return Colors.amber.shade800;
      case 'BNPL_OVERDUE_DAILY':
      case 'SPENDING_LIMIT_100':
        return Colors.redAccent;
      case 'BNPL_STATUS':
      case 'SPENDING_LIMIT_80':
        return Colors.orange;
      case 'GROUP_INVITE':
      case 'GROUP_EVENT':
        return Colors.indigo;
      case 'SECURITY':
        return Colors.blueGrey;
      default:
        return Colors.blue;
    }
  }

  void _handleNotificationTap(NotificationItem item) {
    if (!item.isRead) {
      ref.read(notificationActionProvider.notifier).markAsRead(item.id);
    }

    // Deep-linking based on notification type
    switch (item.type) {
      case 'BNPL_REMINDER_D3':
      case 'BNPL_REMINDER_D0':
      case 'BNPL_OVERDUE_DAILY':
      case 'BNPL_STATUS':
        Navigator.pushNamed(context, '/bnpl/debts');
        break;
      case 'GROUP_INVITE':
        Navigator.pushNamed(context, '/group-funds/invitations');
        break;
      case 'GROUP_EVENT':
        Navigator.pushNamed(context, '/group-funds');
        break;
      default:
        // Show details dialog
        _showNotificationDialog(item);
        break;
    }
  }

  void _showNotificationDialog(NotificationItem item) {
    final formattedBody = AppFormatter.formatNotificationText(item.body);
    final title = _displayTitle(item);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Text(formattedBody, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: AppTheme.surface2,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 21, color: AppTheme.textSecondary),
          tooltip: 'Quay lại',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Trung tâm thông báo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, size: 21, color: AppTheme.textSecondary),
            tooltip: 'Đọc tất cả',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () async {
              await ref.read(notificationActionProvider.notifier).markAllAsRead();
              if (!context.mounted) return;
              AppFeedback.showSuccess(context, 'Đã đánh dấu tất cả thông báo là đã đọc');
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          dividerColor: AppTheme.border,
          dividerHeight: 0.5,
          labelColor: AppTheme.textAccent,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.fillAccent,
          tabs: const [
            Tab(text: 'Tất cả'),
            Tab(text: 'Chưa đọc'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotificationList(unreadOnly: false),
          _buildNotificationList(unreadOnly: true),
        ],
      ),
    );
  }

  Widget _buildNotificationList({required bool unreadOnly}) {
    final listAsync = ref.watch(notificationListProvider(unreadOnly));

    return listAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text('Lỗi: $err', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.invalidate(notificationListProvider(unreadOnly)),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  unreadOnly ? Icons.mark_email_read_outlined : Icons.notifications_off_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  unreadOnly ? 'Không có thông báo chưa đọc nào' : 'Bạn chưa có thông báo nào',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(notificationListProvider(unreadOnly));
            ref.invalidate(unreadCountProvider);
          },
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              final icon = _getNotificationIconForItem(item);
              final iconColor = _getNotificationColor(item.type);
              final displayTitle = _displayTitle(item);
              final formattedBody = AppFormatter.formatNotificationText(item.body);

              return ListTile(
                tileColor: item.isRead ? null : AppTheme.fillAccent.withValues(alpha: 0.05),
                leading: CircleAvatar(
                  backgroundColor: iconColor.withValues(alpha: 0.12),
                  child: Icon(icon, color: iconColor),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        displayTitle,
                        style: TextStyle(
                          fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w600,
                          fontSize: 14.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: AppTheme.fillAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      formattedBody,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatRelativeTime(item.createdAt),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                onTap: () => _handleNotificationTap(item),
              );
            },
          ),
        );
      },
    );
  }
}
