import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/roll.dart';

const _table = 'filament_rolls';
const _columns =
    'id, brand, color, net_weight_g::text, purchase_price::text, '
    'shipping_cost::text, purchase_date, is_archived';
const _summary = '$_columns, created_at, type:material_types(name)';

/// [recordColumns] já traz o `created_at`.
const _detail =
    '$_columns, notes, $recordColumns, '
    'type:material_types(id, name, version, default_cost_per_kg::text)';

const _option =
    '$_columns, material_type_id, created_at, type:material_types(name)';

const _order = {
  RollSort.newest: ('created_at', false),
  RollSort.costAsc: ('cost_per_gram', true),
  RollSort.costDesc: ('cost_per_gram', false),
  RollSort.purchaseNewest: ('purchase_date', false),
  RollSort.purchaseOldest: ('purchase_date', true),
};

/// Consultas dos rolos.
class RollDatasource {
  RollDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(ListQuery<RollFilters> query) {
    final filters = query.filters;
    PostgrestFilterBuilder<PostgrestList> filtered(String columns) {
      var builder = _client.from(_table).select(columns);
      if (filters.status != RollStatus.all) {
        builder = builder.eq(
          'is_archived',
          filters.status == RollStatus.archived,
        );
      }
      final type = filters.type;
      if (type != null) builder = builder.eq('material_type_id', type.id);
      if (query.search.isNotEmpty) {
        builder = builder.ilike(
          'search_text',
          '%${escapeSearch(query.search)}%',
        );
      }
      return builder;
    }

    final (column, ascending) = _order[filters.sort]!;
    return fetchPage(
      query.page,
      (from, to) =>
          filtered(_summary)
              .order(column, ascending: ascending, nullsFirst: false)
              .order('id', ascending: true)
              .range(from, to)
              .count(CountOption.exact),
      () => filtered('id').count(CountOption.exact).then((r) => r.count),
      size: query.size,
    );
  }

  Future<List<Map<String, dynamic>>> listActive() => fetchAll(
    (from, to) => _client
        .from(_table)
        .select(_option)
        .eq('is_archived', false)
        .order('created_at', ascending: false)
        .order('id', ascending: true)
        .range(from, to)
        .count(CountOption.exact),
    (row) => row['id'] as String,
  );

  Future<Map<String, dynamic>?> find(String id) =>
      _client.from(_table).select('id, $_detail').eq('id', id).maybeSingle();

  Future<String> insert(Map<String, Object?> values) async {
    final row = await _client.from(_table).insert(values).select('id').single();
    return row['id'] as String;
  }

  /// Zero linhas: conflito ou excluído.
  Future<void> update(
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

  /// `false` quando nada foi excluído.
  Future<bool> delete(String id) async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    return rows.isNotEmpty;
  }
}
