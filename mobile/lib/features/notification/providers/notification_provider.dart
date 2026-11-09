import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_item.dart';
import '../models/notification_stats.dart';
import '../repositories/notification_repository.dart';

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final stats = await repo.getUnreadCount();
  return stats.unreadCount;
});

final notificationListProvider = FutureProvider.autoDispose.family<List<NotificationItem>, bool>((ref, unreadOnly) async {
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getNotifications(unreadOnly: unreadOnly);
});

final notificationActionProvider = StateNotifierProvider<NotificationActionNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(notificationRepositoryProvider);
  return NotificationActionNotifier(repo, ref);
});

class NotificationActionNotifier extends StateNotifier<AsyncValue<void>> {
  final NotificationRepository _repo;
  final Ref _ref;

  NotificationActionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<void> markAsRead(String id) async {
    state = const AsyncValue.loading();
    try {
      await _repo.markAsRead(id);
      _ref.invalidate(unreadCountProvider);
      _ref.invalidate(notificationListProvider(false));
      _ref.invalidate(notificationListProvider(true));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> markAllAsRead() async {
    state = const AsyncValue.loading();
    try {
      await _repo.markAllAsRead();
      _ref.invalidate(unreadCountProvider);
      _ref.invalidate(notificationListProvider(false));
      _ref.invalidate(notificationListProvider(true));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
