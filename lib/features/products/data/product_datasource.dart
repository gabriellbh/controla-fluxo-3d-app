import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../simulations/data/costing_dto.dart';
import '../domain/product.dart';

const _table = 'products';
const _summary =
    'id, name, sku, is_active, photo_id, created_at, sales_channel_id, '
    'sales_channel_name, fixed_fee_basis, units_per_order, unit_cost::text, '
    'sale_price::text, commission_percent::text, tax_percent::text, '
    'fixed_fee::text, category:product_categories(name)';

/// As colunas do retrato servem aos três grupos; [recordColumns] traz versão,
/// datas e autoria.
final _detail =
    'id, name, sku, description, notes, is_active, photo_id, cost_origin, '
    'extra_costs_description, sale_price::text, $costingSelect, '
    '$recordColumns, category:product_categories(id, name), '
    'simulation:simulations(id, name), '
    'materials:product_materials($materialColumns)';

/// Entre aspas: vírgula e parêntese são sintaxe do `or`.
String _searchFilter(String search) {
  final pattern = '%${escapeSearch(search)}%'.replaceAllMapped(
    RegExp(r'["\\]'),
    (match) => '\\${match[0]}',
  );
  return 'name.ilike."$pattern",sku.ilike."$pattern"';
}

/// Consultas e funções dos produtos.
class ProductDatasource {
  ProductDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(
    ListQuery<ProductFilters> query,
  ) {
    final filters = query.filters;
    PostgrestFilterBuilder<T> apply<T>(PostgrestFilterBuilder<T> builder) {
      var next = builder;
      if (query.search.isNotEmpty) next = next.or(_searchFilter(query.search));
      if (filters.status case final status?) {
        next = next.eq('is_active', status == ProductStatus.active);
      }
      if (filters.category case final category?) {
        next = category.id == null
            ? next.isFilter('category_id', null)
            : next.eq('category_id', category.id!);
      }
      return next;
    }

    final (column, ascending) = switch (filters.sort) {
      ProductSort.newest => ('created_at', false),
      ProductSort.name => ('name', true),
      ProductSort.costAsc => ('unit_cost', true),
      ProductSort.priceDesc => ('sale_price', false),
    };

    return fetchPage(
      query.page,
      (from, to) =>
          apply(_client.from(_table).select(_summary))
              .order(column, ascending: ascending)
              .order('id', ascending: true)
              .range(from, to)
              .count(CountOption.exact),
      () => apply(_client.from(_table).count(CountOption.exact)),
      size: query.size,
    );
  }

  Future<Map<String, dynamic>?> find(String id) =>
      _client.from(_table).select(_detail).eq('id', id).maybeSingle();

  Future<PageResult<Map<String, dynamic>>> costHistory(String id, int page) =>
      fetchPage(
        page,
        (from, to) => _client
            .from('product_cost_history')
            .select(
              'id, previous_cost::text, new_cost::text, reason, changed_at, '
              'author:profiles!changed_by(name)',
            )
            .eq('product_id', id)
            .order('changed_at', ascending: false)
            .order('id', ascending: true)
            .range(from, to)
            .count(CountOption.exact),
        () => _client
            .from('product_cost_history')
            .count(CountOption.exact)
            .eq('product_id', id),
      );

  Future<List<Map<String, dynamic>>> originatedFrom(String simulationId) =>
      _client
          .from(_table)
          .select('id, name, is_active')
          .eq('simulation_id', simulationId)
          .order('name', ascending: true)
          .order('id', ascending: true);

  /// As funções de gravação devolvem só o `id`.
  Future<String> call(String function, Map<String, Object?> params) =>
      _client.rpc<String>(function, params: params);

  /// Zero linhas: conflito ou excluído.
  Future<void> patch(
    String id,
    int version,
    Map<String, Object?> values,
  ) async {
    final rows = await _client
        .from(_table)
        .update(values)
        .eq('id', id)
        .eq('version', version)
        .select('id');
    if (rows.isEmpty) await missedWrite(_client, _table, id);
  }

  /// Zero linhas é `notFound`.
  Future<void> delete(String id) async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const AppError(AppErrorCode.notFound);
  }
}
