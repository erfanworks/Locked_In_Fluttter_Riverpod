import 'package:fpdart/fpdart.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';

abstract class NotificationRepository {
  Future<Either<Failure, NotificationListEntity>> getNotifications({
    required int page,
    required int limit,
  });

  Future<Either<Failure, void>> readAll();

  Future<Either<Failure, void>> readOne(String id);
}