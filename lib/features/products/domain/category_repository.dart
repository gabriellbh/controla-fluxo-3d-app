import '../../../core/records.dart';
import 'category.dart';

/// Toda falha sai como `AppError`.
abstract interface class CategoryRepository {
  /// Por nome.
  Future<List<Category>> list();

  Future<String> create(String name);

  Future<void> rename(RecordTarget target, String name);

  /// Os produtos ficam sem categoria.
  Future<void> remove(String id);
}
