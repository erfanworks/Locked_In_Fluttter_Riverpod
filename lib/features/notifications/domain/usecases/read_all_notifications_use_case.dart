import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/notifications/domain/repositories/notification_repository.dart';

@lazySingleton
class ReadAllNotificationsUseCase {
  final NotificationRepository _repository;

  ReadAllNotificationsUseCase(this._repository);

  Future<Either<Failure, void>> call() => _repository.readAll();
}