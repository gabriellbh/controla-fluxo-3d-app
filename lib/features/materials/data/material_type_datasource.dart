import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';

const _table = 'material_types';
const _summary = 'id, name, default_cost_per_kg::text, default_cost_updated_at';

/// PM7: contagem de rolos por situação, na mesma consulta.
const _counts = 'active:filament_rolls(count), archived:filament_rolls(count)';

/// Consultas dos tipos de material.
class MaterialTypeDatasource {
  MaterialTypeDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(
    int page,
    int size,
    String search,
  ) {
    PostgrestFilterBuilder<PostgrestList> filtered(String columns) {
      final query = _client.from(_table).select(columns);
      return search.isEmpty
          ? query
          : query.ilike('name', '%${escapeSearch(search)}%');
    }

    return fetchPage(
      page,
      (from, to) =>
          filtered('$_summary, $_counts')
              .eq('active.is_archived', false)
              .eq('archived.is_archived', true)
              .order('name', ascending: true)
              .order('id', ascending: true)
              .range(from, to)
              .count(CountOption.exact),
      () => filtered('id').count(CountOption.exact).then((r) => r.count),
      size: size,
    );
  }

  Future<List<Map<String, dynamic>>> listWithCosts() => fetchAll(
    (from, to) => _client
        .from(_table)
        .select(_summary)
        .order('name', ascending: true)
        .order('id', ascending: true)
        .range(from, to)
        .count(CountOption.exact),
    (row) => row['id'] as String,
  );

  Future<PostgrestList> options() => _client
      .from(_table)
      .select('id, name')
      .order('name', ascending: true)
      .order('id', ascending: true);

  Future<Map<String, dynamic>?> find(String id) => _client
      .from(_table)
      .select('$_summary, $recordColumns')
      .eq('id', id)
      .maybeSingle();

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
