import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/notifications/domain/repositories/notification_repository.dart';

@lazySingleton
class ReadNotificationUseCase {
  final NotificationRepository _repository;

  ReadNotificationUseCase(this._repository);

  Future<Either<Failure, void>> call(String id) => _repository.readOne(id);
}