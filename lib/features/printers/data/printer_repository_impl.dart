import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/printer.dart';
import '../domain/printer_repository.dart';
import 'printer_datasource.dart';
import 'printer_dto.dart';

const printerEntity = 'printer';

final class PrinterRepositoryImpl implements PrinterRepository {
  PrinterRepositoryImpl(this._source, this._changes, this._signals);

  final PrinterDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<PrinterSummary>> list(ListQuery<PrinterFilters> query) =>
      guardRead(_signals, () async {
        final page = await _source.list(query);
        return PageResult(
          page.items.map(toPrinterSummary).toList(),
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
  Future<List<PrinterOption>> listActive() => guardRead(
    _signals,
    () async => (await _source.listActive()).map(toPrinterOption).toList(),
  );

  @override
  Future<Printer> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toPrinter(row);
  });

  @override
  Future<PrinterSummary?> findDefault() => guardRead(_signals, () async {
    final row = await _source.findDefault();
    return row == null ? null : toPrinterSummary(row);
  });

  @override
  Future<int> countIncomplete() => guardRead(_signals, _source.countIncomplete);

  @override
  Future<String> create(PrinterInput input) async {
    final id = await guardWrite(
      _signals,
      () => _source.create(printerParams(input)),
    );
    _changes.publish(printerEntity, id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, PrinterInput input) async {
    await guardWrite(
      _signals,
      () => _source.update(target.id, target.version, printerParams(input)),
    );
    _changes.publish(printerEntity, target.id);
    return target.id;
  }

  @override
  Future<void> setDefault(RecordTarget target) async {
    await guardWrite(
      _signals,
      () => _source.setDefault(target.id, target.version),
    );
    // A anterior também mudou.
    _changes.publishAll(printerEntity);
  }

  /// O banco recusa padrão arquivada: sai das duas juntas.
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
    _changes.publish(printerEntity, target.id);
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () async {
      if (!await _source.delete(id)) {
        throw const AppError(AppErrorCode.notFound);
      }
    }, op: Operation.delete);
    _changes.publish(printerEntity, id);
  }
}
