import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.title,
    required super.message,
    required super.type,
    required super.isRead,
    required super.createdAt,
    super.referenceId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['filePath']?.toString() ?? 'general',
      isRead: json['isRead'] == true,
      referenceId: json['referenceId']?.toString(),
      createdAt:
      DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class NotificationListModel extends NotificationListEntity {
  const NotificationListModel({
    required super.items,
    required super.unreadCount,
    required super.page,
    required super.totalPage,
    required super.total,
  });

  /// Response shape:
  /// { pagination: {...}, data: { unreadCount: n, data: [ ... ] } }
  factory NotificationListModel.fromJson(Map<String, dynamic> json) {
    final outer = json['data'];
    final inner = outer is Map ? outer['data'] : null;

    final items = inner is List
        ? inner
        .whereType<Map>()
        .map(
          (e) =>
          NotificationModel.fromJson(Map<String, dynamic>.from(e)),
    )
        .toList()
        : <NotificationModel>[];

    final unreadCount = outer is Map
        ? (outer['unreadCount'] as num?)?.toInt() ?? 0
        : 0;

    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'] as Map)
        : <String, dynamic>{};

    return NotificationListModel(
      items: items,
      unreadCount: unreadCount,
      page: (pagination['page'] as num?)?.toInt() ?? 1,
      totalPage: (pagination['totalPage'] as num?)?.toInt() ?? 1,
      total: (pagination['total'] as num?)?.toInt() ?? items.length,
    );
  }
}