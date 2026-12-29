import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/channel.dart';
import '../domain/channel_repository.dart';
import 'channel_datasource.dart';
import 'channel_dto.dart';

const channelEntity = 'channel';

final class ChannelRepositoryImpl implements ChannelRepository {
  ChannelRepositoryImpl(this._source, this._changes, this._signals);

  final ChannelDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<ChannelSummary>> list(ListQuery<ChannelFilters> query) =>
      guardRead(_signals, () async {
        final page = await _source.list(query);
        return PageResult(
          page.items.map(toChannelSummary).toList(),
          page.total,
        );
      });

  @override
  Future<List<ArchivableOption>> listOptions() => guardRead(
    _signals,
    () async => [
      for (final row in await _source.listOptions())
        (
          id: row['id'] as String,
          name: row['name'] as String,
          isArchived: row['is_archived'] as bool,
        ),
    ],
  );

  @override
  Future<List<ChannelSummary>> listActive() => guardRead(
    _signals,
    () async => (await _source.listActive()).map(toChannelSummary).toList(),
  );

  @override
  Future<Channel> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toChannel(row);
  });

  @override
  Future<ChannelSummary?> findDefault() => guardRead(_signals, () async {
    final row = await _source.findDefault();
    return row == null ? null : toChannelSummary(row);
  });

  @override
  Future<ChannelCounts> counts() => guardRead(_signals, _source.counts);

  @override
  Future<String> create(ChannelInput input) async {
    final id = await guardWrite(
      _signals,
      () => _source.create(channelValues(input)),
    );
    _changes.publish(channelEntity, id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, ChannelInput input) async {
    await _patch(target, channelValues(input));
    return target.id;
  }

  @override
  Future<void> setDefault(RecordTarget target) async {
    await guardWrite(
      _signals,
      () => _source.setDefault(target.id, target.version),
    );
    // O anterior também mudou.
    _changes.publishAll(channelEntity);
  }

  /// O banco recusa padrão arquivado: sai das duas juntas.
  @override
  Future<void> archive(RecordTarget target) =>
      _patch(target, {'is_archived': true, 'is_default': false});

  @override
  Future<void> reactivate(RecordTarget target) =>
      _patch(target, {'is_archived': false});

  Future<void> _patch(RecordTarget target, Map<String, Object?> values) async {
    await guardWrite(
      _signals,
      () => _source.patch(target.id, target.version, values),
    );
    _changes.publish(channelEntity, target.id);
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () async {
      if (!await _source.delete(id)) {
        throw const AppError(AppErrorCode.notFound);
      }
    }, op: Operation.delete);
    _changes.publish(channelEntity, id);
  }
}
