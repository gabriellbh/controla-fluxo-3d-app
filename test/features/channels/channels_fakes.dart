import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel_repository.dart';

import '../materials/materials_fakes.dart';

const _at = '2026-12-05T12:00:00+00:00';

/// [input] nulo é canal só com nome, não configurado.
typedef FakeChannel = ({
  String name,
  ChannelInput? input,
  int version,
  bool isDefault,
  bool archived,
});

ChannelInput channelInput(
  String name, {
  String commission = '14.00',
  String tax = '6.00',
  String fee = '4.00',
  FixedFeeBasis? basis = FixedFeeBasis.perOrder,
  String margin = '30.00',
  String packaging = '1.50',
  String? notes,
}) => (
  name: name,
  commission: Decimal(commission),
  tax: Decimal(tax),
  fixedFee: Decimal(fee),
  fixedFeeBasis: basis,
  targetMargin: Decimal(margin),
  packagingCost: Decimal(packaging),
  notes: notes,
);

/// Canais em memória.
class FakeChannels implements ChannelRepository {
  FakeChannels([RecordChanges? changes]) : changes = changes ?? RecordChanges();

  final RecordChanges changes;
  final channels = <String, FakeChannel>{};
  final inUse = <String>{};
  AppErrorCode? failRead;
  AppErrorCode? failDefault;
  AppErrorCode? failWrite;
  int writes = 0;
  int _next = 0;
  ListQuery<ChannelFilters>? lastQuery;

  String _add(FakeChannel channel) {
    final id = fakeId(200 + ++_next);
    channels[id] = channel;
    return id;
  }

  String add(
    ChannelInput input, {
    bool isDefault = false,
    bool archived = false,
  }) => _add((
    name: input.name,
    input: input,
    version: 1,
    isDefault: isDefault,
    archived: archived,
  ));

  String addBlank(String name, {bool isDefault = false}) => _add((
    name: name,
    input: null,
    version: 1,
    isDefault: isDefault,
    archived: false,
  ));

  void _read() {
    final code = failRead;
    if (code != null) throw AppError(code);
  }

  void _write() {
    writes++;
    final code = failWrite;
    if (code != null) throw AppError(code);
  }

  FakeChannel _existing(String id) =>
      channels[id] ?? (throw const AppError(AppErrorCode.notFound));

  FakeChannel _current(RecordTarget target) {
    final channel = _existing(target.id);
    if (channel.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    return channel;
  }

  void _unique(String name, [String? id]) {
    if (channels.entries.any(
      (e) =>
          e.key != id &&
          !e.value.archived &&
          e.value.name.toLowerCase() == name.toLowerCase(),
    )) {
      throw const AppError(AppErrorCode.duplicate);
    }
  }

  ChannelSummary _summary(String id) {
    final c = channels[id]!;
    final i = c.input;
    return ChannelSummary(
      id: id,
      name: c.name,
      commission: i?.commission,
      tax: i?.tax,
      fixedFee: i?.fixedFee,
      fixedFeeBasis: i?.fixedFeeBasis,
      targetMargin: i?.targetMargin,
      packagingCost: i?.packagingCost,
      isConfigured: i != null,
      isDefault: c.isDefault,
      isArchived: c.archived,
    );
  }

  @override
  Future<PageResult<ChannelSummary>> list(
    ListQuery<ChannelFilters> query,
  ) async {
    _read();
    lastQuery = query;
    final status = query.filters.status;
    final ids = channels.keys.where((id) {
      final c = channels[id]!;
      return (status == ChannelStatus.all ||
              c.archived == (status == ChannelStatus.archived)) &&
          c.name.toLowerCase().contains(query.search.toLowerCase());
    }).toList()..sort((a, b) => channels[a]!.name.compareTo(channels[b]!.name));
    return PageResult([
      for (final id in ids.skip((query.page - 1) * query.size).take(query.size))
        _summary(id),
    ], ids.length);
  }

  @override
  Future<List<ArchivableOption>> listOptions() async {
    _read();
    return [
      for (final MapEntry(key: id, value: channel) in channels.entries)
        (id: id, name: channel.name, isArchived: channel.archived),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<ChannelSummary>> listActive() async {
    _read();
    final ids = channels.keys.where((id) => !channels[id]!.archived).toList()
      ..sort((a, b) => channels[a]!.name.compareTo(channels[b]!.name));
    return ids.map(_summary).toList();
  }

  @override
  Future<Channel> find(String id) async {
    _read();
    final c = _existing(id);
    final s = _summary(id);
    return Channel(
      info: RecordInfo(
        id: id,
        version: c.version,
        createdAt: _at,
        updatedAt: _at,
        createdBy: 'Ana',
        updatedBy: 'Ana',
      ),
      id: id,
      name: s.name,
      commission: s.commission,
      tax: s.tax,
      fixedFee: s.fixedFee,
      fixedFeeBasis: s.fixedFeeBasis,
      targetMargin: s.targetMargin,
      packagingCost: s.packagingCost,
      notes: c.input?.notes,
      isConfigured: s.isConfigured,
      isDefault: s.isDefault,
      isArchived: s.isArchived,
    );
  }

  @override
  Future<ChannelSummary?> findDefault() async {
    _read();
    final code = failDefault;
    if (code != null) throw AppError(code);
    final id = channels.keys.where((id) => channels[id]!.isDefault).firstOrNull;
    return id == null ? null : _summary(id);
  }

  @override
  Future<ChannelCounts> counts() async {
    _read();
    final active = channels.values.where((c) => !c.archived);
    return (
      active: active.length,
      notConfigured: active.where((c) => c.input == null).length,
    );
  }

  void _put(String id, {ChannelInput? input, bool? isDefault, bool? archived}) {
    final c = _existing(id);
    channels[id] = (
      name: input?.name ?? c.name,
      input: input ?? c.input,
      version: c.version + 1,
      isDefault: isDefault ?? c.isDefault,
      archived: archived ?? c.archived,
    );
  }

  @override
  Future<String> create(ChannelInput input) async {
    _write();
    _unique(input.name);
    final id = add(input);
    changes.publish('channel', id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, ChannelInput input) async {
    _write();
    _current(target);
    _unique(input.name, target.id);
    _put(target.id, input: input);
    changes.publish('channel', target.id);
    return target.id;
  }

  @override
  Future<void> setDefault(RecordTarget target) async {
    _write();
    _current(target);
    for (final id in channels.keys.toList()) {
      if (channels[id]!.isDefault) _put(id, isDefault: false);
    }
    _put(target.id, isDefault: true);
    changes.publishAll('channel');
  }

  @override
  Future<void> archive(RecordTarget target) async {
    _write();
    _current(target);
    _put(target.id, archived: true, isDefault: false);
    changes.publish('channel', target.id);
  }

  @override
  Future<void> reactivate(RecordTarget target) async {
    _write();
    final c = _current(target);
    _unique(c.name, target.id);
    _put(target.id, archived: false);
    changes.publish('channel', target.id);
  }

  @override
  Future<void> remove(String id) async {
    _write();
    _existing(id);
    if (inUse.contains(id)) throw const AppError(AppErrorCode.inUse);
    channels.remove(id);
    changes.publish('channel', id);
  }
}
