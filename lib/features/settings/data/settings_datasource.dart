import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../infrastructure/supabase/record_access.dart';

const _table = 'app_settings';
const _columns =
    'id, energy_tariff::text, energy_tariff_updated_on, energy_notes, '
    'maintenance_mode, maintenance_cost_per_hour::text, '
    'maintenance_monthly_budget::text, maintenance_monthly_hours, '
    'labor_cost_per_hour::text, failure_rate_percent::text, $recordColumns';

/// A linha única de parâmetros.
class SettingsDatasource {
  SettingsDatasource(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>?> find() =>
      _client.from(_table).select(_columns).maybeSingle();

  /// Zero linhas: conflito ou sem acesso.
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
