import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/sao_paulo.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/simulation.dart';
import 'costing_dto.dart';
import 'simulation_dto.dart';

const _table = 'simulations';
const _summary =
    'id, name, created_at, status, printer_name, sales_channel_name, pieces, '
    'unit_cost::text, suggested_price::text, net_margin_percent::text';

const _byType = 'material:simulation_materials!inner(position)';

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
  ) {
    final filters = query.filters;
    final type = filters.materialType;
    PostgrestFilterBuilder<T> apply<T>(PostgrestFilterBuilder<T> builder) {
      var next = builder;
      if (query.search.isNotEmpty) {
        next = next.ilike('name', '%${escapeSearch(query.search)}%');
      }
      if (filters.status case final status?) {
        next = next.eq('status', simulationStatuses[status]!);
      }
      if (filters.printer case final printer?) {
        next = next.eq('printer_id', printer.id);
      }
      if (filters.channel case final channel?) {
        next = next.eq('sales_channel_id', channel.id);
      }
      if (type != null) next = next.eq('material.material_type_id', type.id);
      // Os dois dias entram.
      if (filters.from case final from?) {
        next = next.gte('created_at', saoPauloDayStart(from));
      }
      if (filters.to case final to?) {
        next = next.lt('created_at', saoPauloDayStart(to, 1));
      }
      return next;
    }

    // Só entra com o filtro por tipo: o PostgREST agrupa por simulação.
    final columns = type == null ? _summary : '$_summary, $_byType';
    final (column, ascending) = switch (filters.sort) {
      SimulationSort.newest => ('created_at', false),
      SimulationSort.name => ('name', true),
      SimulationSort.costAsc => ('unit_cost', true),
      SimulationSort.priceDesc => ('suggested_price', false),
      SimulationSort.marginDesc => ('net_margin_percent', false),
    };

    return fetchPage(
      query.page,
      (from, to) => apply(_client.from(_table).select(columns))
          // Só a margem pode ser nula; ela fica no fim.
          .order(column, ascending: ascending, nullsFirst: false)
          .order('id', ascending: true)
          .range(from, to)
          .count(CountOption.exact),
      () => type == null
          ? apply(_client.from(_table).count(CountOption.exact))
          : apply(_client.from(_table).select('id, $_byType'))
                .count(CountOption.exact)
                .then((result) => result.count),
      size: query.size,
    );
  }

  Future<List<Map<String, dynamic>>> findMany(List<String> ids) =>
      _client.from(_table).select(_detail).inFilter('id', ids);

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

  Future<String> update(
    String id,
    int version,
    Map<String, Object?> simulation,
    List<Map<String, Object?>> materials,
  ) => _client.rpc<String>(
    'update_simulation',
    params: {
      'p_id': id,
      'p_version': version,
      'p_simulation': simulation,
      'p_materials': materials,
    },
  );

  /// Zero linhas é `notFound`.
  Future<void> delete(String id) async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const AppError(AppErrorCode.notFound);
  }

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
