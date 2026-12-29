import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/simulation.dart';
import 'costing_dto.dart';

const _table = 'simulations';
const _summary =
    'id, name, created_at, status, printer_name, sales_channel_name, pieces, '
    'unit_cost::text, suggested_price::text, net_margin_percent::text';

/// [recordColumns] traz versão, datas e autoria.
final _detail =
    'id, name, description, notes, status, extra_costs_description, '
    '$costingSelect, $recordColumns, '
    'materials:simulation_materials($materialColumns)';

/// Consultas e função das simulações.
class SimulationDatasource {
  SimulationDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(
    ListQuery<SimulationFilters> query,
  ) => fetchPage(
    query.page,
    (from, to) => _client
        .from(_table)
        .select(_summary)
        .order('created_at', ascending: false)
        .order('id', ascending: true)
        .range(from, to)
        .count(CountOption.exact),
    () => _client.from(_table).count(CountOption.exact),
    size: query.size,
  );

  Future<Map<String, dynamic>?> find(String id) =>
      _client.from(_table).select(_detail).eq('id', id).maybeSingle();

  /// A mais recente, só com o primeiro material.
  Future<Map<String, dynamic>?> latestMaterial() => _client
      .from(_table)
      .select(
        'materials:simulation_materials(material_type_id, filament_roll_id)',
      )
      .order('created_at', ascending: false)
      .order('id', ascending: true)
      .order('position', referencedTable: 'materials', ascending: true)
      .limit(1, referencedTable: 'materials')
      .limit(1)
      .maybeSingle();

  Future<String> create(
    Map<String, Object?> simulation,
    List<Map<String, Object?>> materials,
  ) => _client.rpc<String>(
    'create_simulation',
    params: {'p_simulation': simulation, 'p_materials': materials},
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
}
