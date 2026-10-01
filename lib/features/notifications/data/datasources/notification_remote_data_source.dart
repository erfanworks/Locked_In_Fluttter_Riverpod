import 'package:injectable/injectable.dart';
import 'package:locked_in/core/constants/api_endpoints.dart';
import 'package:locked_in/core/network/api_service.dart';
import 'package:locked_in/features/notifications/data/models/notification_model.dart';

abstract class NotificationRemoteDataSource {
  Future<NotificationListModel> getNotifications({
    required int page,
    required int limit,
  });

  Future<void> readAll();

  Future<void> readOne(String id);
}

@LazySingleton(as: NotificationRemoteDataSource)
class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  @override
  Future<NotificationListModel> getNotifications({
    required int page,
    required int limit,
  }) async {
    final response = await ApiService.get(
      '${ApiEndpoints.allNotification}?page=$page&limit=$limit',
    );

    if (response.isSuccess) {
      return NotificationListModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    }
    throw Exception(response.message);
  }

  @override
  Future<void> readAll() async {
    final response = await ApiService.patch(
      ApiEndpoints.readAllNotification,
      body: <String, dynamic>{},
    );

    if (!response.isSuccess) {
      throw Exception(response.message);
    }
  }

  @override
  Future<void> readOne(String id) async {
    final response = await ApiService.patch(
      ApiEndpoints.readSingleNotification.replaceFirst('{notificationId}', id),
      body: <String, dynamic>{},
    );

    if (!response.isSuccess) {
      throw Exception(response.message);
    }
  }
}