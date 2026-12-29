import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import 'product_repository_impl.dart';

const categoryEntity = 'productCategory';
const _table = 'product_categories';

final class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._client, this._changes, this._signals);

  final SupabaseClient _client;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<List<Category>> list() => guardRead(_signals, () async {
    final rows = await _client
        .from(_table)
        .select('id, name, version, products(count)')
        .order('name', ascending: true)
        .order('id', ascending: true);
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          name: row['name'] as String,
          version: row['version'] as int,
          productCount:
              ((row['products'] as List).firstOrNull as Map?)?['count']
                  as int? ??
              0,
        ),
    ];
  });

  @override
  Future<String> create(String name) async {
    final id = await guardWrite(
      _signals,
      () async =>
          (await _client
                  .from(_table)
                  .insert({'name': name})
                  .select('id')
                  .single())['id']
              as String,
    );
    _changes.publish(categoryEntity, id);
    return id;
  }

  @override
  Future<void> rename(RecordTarget target, String name) async {
    await guardWrite(_signals, () async {
      final rows = await _client
          .from(_table)
          .update({'name': name})
          .eq('id', target.id)
          .eq('version', target.version)
          .select('id');
      if (rows.isEmpty) await missedWrite(_client, _table, target.id);
    });
    _published(target.id);
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () async {
      final rows = await _client
          .from(_table)
          .delete()
          .eq('id', id)
          .select('id');
      if (rows.isEmpty) throw const AppError(AppErrorCode.notFound);
    }, op: Operation.delete);
    _published(id);
  }

  /// Os produtos da categoria mostram o nome e mudam de versão.
  void _published(String id) {
    _changes
      ..publish(categoryEntity, id)
      ..publishAll(productEntity);
  }
}
