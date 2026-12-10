class NotificationModel {
  final List<NotificationItem> notifications;
  final int unreadCount;
  final int page;
  final int limit;
  final bool hasMore;

  NotificationModel({
    required this.notifications,
    required this.unreadCount,
    required this.page,
    required this.limit,
    required this.hasMore,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      notifications: (json['notifications'] as List)
          .map((e) => NotificationItem.fromJson(e))
          .toList(),
      unreadCount: json['unread_count'] ?? 0,
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 20,
      hasMore: json['has_more'] ?? false,
    );
  }
}

class NotificationItem {
  final int id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final String createdAtHuman;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    required this.createdAtHuman,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'],
      title: json['title'],
      body: json['body'],
      isRead: json['is_read'] ?? false,
      createdAt: DateTime.parse(json['created_at'] ?? '').toLocal(),
      createdAtHuman: json['created_at_human'],
    );
  }

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      createdAtHuman: createdAtHuman,
    );
  }
}