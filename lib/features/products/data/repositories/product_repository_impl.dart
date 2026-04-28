// ============================================================================
//  features/products/data/repositories/product_repository_impl.dart
// ============================================================================

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_local_datasource.dart';
import '../datasources/product_remote_datasource.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource remoteDataSource;
  final ProductLocalDataSource localDataSource;

  const ProductRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<ProductEntity>>> getProducts() async {
    try {
      final remoteProducts = await remoteDataSource.fetchProducts();

      await localDataSource.cacheProducts(remoteProducts);

      return Right(remoteProducts.map((m) => m.toEntity()).toList());
    } catch (_) {
      try {
        final cachedProducts = await localDataSource.getCachedProducts();

        return Right(cachedProducts.map((m) => m.toEntity()).toList());
      } catch (e) {
        return Left(
          DatabaseFailure(
            message: 'No hay conexión y no hay productos guardados en caché',
          ),
        );
      }
    }
  }

  @override
  Future<Either<Failure, ProductEntity>> getProductById(int id) async {
    try {
      final model = await remoteDataSource.fetchProductById(id);

      await localDataSource.cacheProducts([model]);

      return Right(model.toEntity());
    } catch (_) {
      try {
        final cached = await localDataSource.getCachedProductById(id);

        return Right(cached.toEntity());
      } catch (e) {
        return Left(
          DatabaseFailure(
            message: 'No hay conexión y el producto no está en caché',
          ),
        );
      }
    }
  }

  @override
  Future<Either<Failure, List<ProductEntity>>> searchProducts(
    String query,
  ) async {
    try {
      final cached = await localDataSource.getCachedProducts();
      final q = query.trim().toLowerCase();

      if (q.isEmpty) {
        return Right(cached.map((m) => m.toEntity()).toList());
      }

      final results = cached
          .where(
            (m) =>
                m.name.toLowerCase().contains(q) ||
                m.description.toLowerCase().contains(q) ||
                m.category.toLowerCase().contains(q) ||
                (m.artisan ?? '').toLowerCase().contains(q) ||
                (m.origin ?? '').toLowerCase().contains(q),
          )
          .map((m) => m.toEntity())
          .toList();

      return Right(results);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, List<ProductEntity>>> getProductsByCategory(
    ProductCategory category,
  ) async {
    try {
      final cached = await localDataSource.getCachedProducts();

      final results = cached
          .where((m) => m.category == category.name)
          .map((m) => m.toEntity())
          .toList();

      return Right(results);
    } catch (_) {
      return const Right([]);
    }
  }

  @override
  Future<Either<Failure, void>> cacheProducts(
    List<ProductEntity> products,
  ) async {
    try {
      final models = products.map(ProductModel.fromEntity).toList();

      await localDataSource.cacheProducts(models);

      return const Right(null);
    } on DatabaseException catch (e) {
      return Left(DatabaseFailure(message: e.message));
    }
  }
}
