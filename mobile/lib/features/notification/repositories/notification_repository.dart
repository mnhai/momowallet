import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/notification_item.dart';
import '../models/notification_stats.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return NotificationRepository(dio);
});

class NotificationRepository {
  final Dio _dio;

  NotificationRepository(this._dio);

  Future<List<NotificationItem>> getNotifications({
    int page = 0,
    int size = 20,
    bool unreadOnly = false,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.notifications,
      queryParameters: {
        'page': page,
        'size': size,
        'unreadOnly': unreadOnly,
      },
    );

    final data = response.data['data'];
    final items = data['items'] as List<dynamic>? ?? [];
    return items.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<NotificationStats> getUnreadCount() async {
    final response = await _dio.get(ApiEndpoints.notificationsUnreadCount);
    return NotificationStats.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<NotificationItem> markAsRead(String id) async {
    final response = await _dio.put(ApiEndpoints.notificationRead(id));
    return NotificationItem.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<int> markAllAsRead() async {
    final response = await _dio.put(ApiEndpoints.notificationsReadAll);
    final data = response.data['data'];
    return (data['markedCount'] as num?)?.toInt() ?? 0;
  }
}
