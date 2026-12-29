import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'printer.dart';

/// Toda falha sai como `AppError`.
abstract interface class PrinterRepository {
  Future<PageResult<PrinterSummary>> list(ListQuery<PrinterFilters> query);

  /// As não arquivadas, todas, por nome.
  /// Todos, com os arquivados, por nome.
  Future<List<ArchivableOption>> listOptions();

  Future<List<PrinterOption>> listActive();

  /// `null` quando não há impressora padrão.
  Future<PrinterSummary?> findDefault();

  /// `notFound` quando não existe.
  Future<Printer> find(String id);

  Future<String> create(PrinterInput input);

  Future<String> update(RecordTarget target, PrinterInput input);

  /// Só uma é a padrão.
  Future<void> setDefault(RecordTarget target);

  /// Arquivar a padrão deixa o sistema sem nenhuma.
  Future<void> archive(RecordTarget target);

  Future<void> reactivate(RecordTarget target);

  Future<void> remove(String id);

  /// Não arquivadas com cadastro incompleto.
  Future<int> countIncomplete();
}
