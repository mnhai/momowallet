class NotificationStats {
  final int unreadCount;

  NotificationStats({required this.unreadCount});

  factory NotificationStats.fromJson(Map<String, dynamic> json) {
    return NotificationStats(
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }
}
