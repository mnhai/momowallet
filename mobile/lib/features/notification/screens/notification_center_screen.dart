import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  IconData _getNotificationIcon(String type) {
    switch (type) {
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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.title),
        content: Text(item.body),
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
      appBar: AppBar(
        title: const Text('Trung tâm thông báo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Đọc tất cả',
            onPressed: () async {
              await ref.read(notificationActionProvider.notifier).markAllAsRead();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã đánh dấu tất cả thông báo là đã đọc')),
                );
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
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
              final icon = _getNotificationIcon(item.type);
              final iconColor = _getNotificationColor(item.type);

              return ListTile(
                tileColor: item.isRead ? null : Colors.blue.withOpacity(0.04),
                leading: CircleAvatar(
                  backgroundColor: iconColor.withOpacity(0.12),
                  child: Icon(icon, color: iconColor),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: Colors.blueAccent,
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
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatRelativeTime(item.createdAt),
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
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
