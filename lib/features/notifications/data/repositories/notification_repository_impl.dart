import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:locked_in/core/errors/failures.dart';
import 'package:locked_in/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';
import 'package:locked_in/features/notifications/domain/repositories/notification_repository.dart';

@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;

  NotificationRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, NotificationListEntity>> getNotifications({
    required int page,
    required int limit,
  }) async {
    try {
      final result = await _remoteDataSource.getNotifications(
        page: page,
        limit: limit,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> readAll() async {
    try {
      await _remoteDataSource.readAll();
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> readOne(String id) async {
    try {
      await _remoteDataSource.readOne(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}