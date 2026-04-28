// ============================================================================
//  features/favorites/data/repositories/favorite_repository_impl.dart
// ============================================================================

import 'package:dartz/dartz.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/repositories/favorite_repository.dart';
import '../datasources/favorite_local_datasource.dart';

class FavoriteRepositoryImpl implements FavoriteRepository {
  final FavoriteLocalDataSource localDataSource;
  final AppDatabase db;

  const FavoriteRepositoryImpl({
    required this.localDataSource,
    required this.db,
  });

  @override
  Future<Either<Failure, List<FavoriteEntity>>> getFavorites() async {
    try {
      final models = await localDataSource.getFavorites();
      return Right(models.map((m) => m.toEntity()).toList());
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, void>> addFavorite(
    int productId,
    String productName,
  ) async {
    try {
      await localDataSource.addFavorite(productId, productName);

      await db.into(db.syncQueue).insert(
            SyncQueueCompanion.insert(
              action: 'add_favorite',
              productId: productId,
            ),
          );

      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeFavorite(int productId) async {
    try {
      await localDataSource.removeFavorite(productId);

      await db.into(db.syncQueue).insert(
            SyncQueueCompanion.insert(
              action: 'remove_favorite',
              productId: productId,
            ),
          );

      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isFavorite(int productId) async {
    try {
      final result = await localDataSource.isFavorite(productId);
      return Right(result);
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    }
  }

  // 🔥 SINCRONIZACIÓN DE ACCIONES PENDIENTES
  Future<Either<Failure, void>> syncPendingActions() async {
    try {
      final pendingActions = await db.select(db.syncQueue).get();

      for (final action in pendingActions) {
        // Aquí iría la llamada real al backend.
        // Como el proyecto usa almacenamiento local/demo, simulamos sync exitoso.

        if (action.action == 'add_favorite') {
          // Simulación: favorito ya está guardado localmente.
        }

        if (action.action == 'remove_favorite') {
          // Simulación: favorito ya fue eliminado localmente.
        }

        await (db.delete(db.syncQueue)..where((q) => q.id.equals(action.id)))
            .go();
      }

      return const Right(null);
    } catch (e) {
      return Left(
        DatabaseFailure(message: 'Error al sincronizar pendientes: $e'),
      );
    }
  }
}
