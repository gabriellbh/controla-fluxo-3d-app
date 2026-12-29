import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/page_result.dart';
import '../../../infrastructure/supabase/page.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/channel.dart';

const _table = 'sales_channels';
const _summary =
    'id, name, commission_percent::text, tax_percent::text, fixed_fee::text, '
    'fixed_fee_basis, target_margin_percent::text, packaging_cost::text, '
    'is_configured, is_default, is_archived';
const _detail = '$_summary, notes, $recordColumns';

/// Consultas e gravações dos canais de venda.
class ChannelDatasource {
  ChannelDatasource(this._client);

  final SupabaseClient _client;

  Future<PageResult<Map<String, dynamic>>> list(
    ListQuery<ChannelFilters> query,
  ) {
    final status = query.filters.status;
    PostgrestFilterBuilder<PostgrestList> filtered(String columns) {
      var builder = _client.from(_table).select(columns);
      if (status != ChannelStatus.all) {
        builder = builder.eq('is_archived', status == ChannelStatus.archived);
      }
      if (query.search.isNotEmpty) {
        builder = builder.ilike('name', '%${escapeSearch(query.search)}%');
      }
      return builder;
    }

    return fetchPage(
      query.page,
      (from, to) =>
          filtered(_summary)
              .order('name', ascending: true)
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
        .select(_summary)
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

  /// Contagens do banco, sem baixar linhas.
  Future<ChannelCounts> counts() async {
    final (
      active,
      notConfigured,
    ) = await (
      _client.from(_table).count(CountOption.exact).eq('is_archived', false),
      _client
          .from(_table)
          .count(CountOption.exact)
          .eq('is_archived', false)
          .eq('is_configured', false),
    ).wait.onError<ParallelWaitError<dynamic, dynamic>>((error, stack) {
      final (first, second) = error.errors as (AsyncError?, AsyncError?);
      final cause = (first ?? second)!;
      Error.throwWithStackTrace(cause.error, cause.stackTrace);
    });
    return (active: active, notConfigured: notConfigured);
  }

  Future<String> create(Map<String, Object?> values) async {
    final row = await _client.from(_table).insert(values).select('id').single();
    return row['id'] as String;
  }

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

  Future<void> setDefault(String id, int version) => _client.rpc<void>(
    'set_default_sales_channel',
    params: {'p_id': id, 'p_version': version},
  );

  /// `false` quando nada foi excluído.
  Future<bool> delete(String id) async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    return rows.isNotEmpty;
  }
}
