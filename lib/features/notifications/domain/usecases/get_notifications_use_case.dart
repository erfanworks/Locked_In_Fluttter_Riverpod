import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';
import 'package:locked_in/features/notifications/domain/repositories/notification_repository.dart';

@lazySingleton
class GetNotificationsUseCase {
  final NotificationRepository _repository;

  GetNotificationsUseCase(this._repository);

  Future<Either<Failure, NotificationListEntity>> call({
    int page = 1,
    int limit = 10,
  }) => _repository.getNotifications(page: page, limit: limit);
}