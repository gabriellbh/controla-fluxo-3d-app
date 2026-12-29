import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/printer.dart';

const _table = 'printers';
const _summary =
    'id, name, manufacturer, model, purchase_price::text, lifespan_hours, '
    'default_power_w::text, is_default, is_archived';
const _detail =
    '$_summary, max_power_w::text, standby_power_w::text, '
    'maintenance_cost_per_hour::text, notes, has_estimated_power, '
    '$recordColumns, '
    'powers:printer_material_powers(material_type_id, power_w::text, '
    'material:material_types(name))';

const _option =
    'id, name, is_default, purchase_price::text, lifespan_hours, '
    'default_power_w::text, maintenance_cost_per_hour::text, '
    'powers:printer_material_powers(material_type_id, power_w::text, '
    'material:material_types(name))';

const _order = {
  PrinterSort.nameAsc: ('name', true),
  PrinterSort.nameDesc: ('name', false),
  PrinterSort.powerAsc: ('default_power_w', true),
  PrinterSort.powerDesc: ('default_power_w', false),
};

/// Consultas e funções das impressoras.
class PrinterDatasource {
  PrinterDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(
    ListQuery<PrinterFilters> query,
  ) {
    final filters = query.filters;
    PostgrestFilterBuilder<PostgrestList> filtered(String columns) {
      var builder = _client.from(_table).select(columns);
      if (filters.status != PrinterStatus.all) {
        builder = builder.eq(
          'is_archived',
          filters.status == PrinterStatus.archived,
        );
      }
      if (filters.registration != PrinterRegistration.all) {
        builder = builder.eq(
          'is_complete',
          filters.registration == PrinterRegistration.complete,
        );
      }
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

  /// Todas, com as arquivadas, para os filtros.
  Future<List<Map<String, dynamic>>> listOptions() => fetchAll(
    (from, to) => _client
        .from(_table)
        .select('id, name, is_archived')
        .order('name', ascending: true)
        .order('id', ascending: true)
        .range(from, to)
        .count(CountOption.exact),
    (row) => row['id'] as String,
  );

  Future<List<Map<String, dynamic>>> listActive() => fetchAll(
    (from, to) => _client
        .from(_table)
        .select(_option)
        .eq('is_archived', false)
        .order('name', ascending: true)
        .order('id', ascending: true)
        .range(from, to)
        .count(CountOption.exact),
    (row) => row['id'] as String,
  );

  Future<Map<String, dynamic>?> find(String id) =>
      _client.from(_table).select(_detail).eq('id', id).maybeSingle();

  Future<Map<String, dynamic>?> findDefault() => _client
      .from(_table)
      .select(_summary)
      .eq('is_default', true)
      .maybeSingle();

  Future<int> countIncomplete() => _client
      .from(_table)
      .count(CountOption.exact)
      .eq('is_complete', false)
      .eq('is_archived', false);

  Future<String> create(Map<String, Object?> params) =>
      _client.rpc<String>('create_printer', params: params);

  Future<void> update(String id, int version, Map<String, Object?> params) =>
      _client.rpc<String>(
        'update_printer',
        params: {'p_id': id, 'p_version': version, ...params},
      );

  Future<void> setDefault(String id, int version) => _client.rpc<String>(
    'set_default_printer',
    params: {'p_id': id, 'p_version': version},
  );

  /// Zero linhas: conflito ou excluída.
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

  /// `false` quando nada foi excluído.
  Future<bool> delete(String id) async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    return rows.isNotEmpty;
  }
}
