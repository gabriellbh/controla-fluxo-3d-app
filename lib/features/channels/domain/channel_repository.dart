import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'channel.dart';

/// Toda falha sai como `AppError`.
abstract interface class ChannelRepository {
  Future<PageResult<ChannelSummary>> list(ListQuery<ChannelFilters> query);

  /// Os não arquivados, todos, por nome.
  /// Todos, com os arquivados, por nome.
  Future<List<ArchivableOption>> listOptions();

  Future<List<ChannelSummary>> listActive();

  /// `notFound` quando não existe.
  Future<Channel> find(String id);

  /// `null` quando não há canal padrão.
  Future<ChannelSummary?> findDefault();

  Future<ChannelCounts> counts();

  Future<String> create(ChannelInput input);

  Future<String> update(RecordTarget target, ChannelInput input);

  /// Só um é o padrão.
  Future<void> setDefault(RecordTarget target);

  /// Arquivar o padrão deixa o sistema sem nenhum.
  Future<void> archive(RecordTarget target);

  Future<void> reactivate(RecordTarget target);

  Future<void> remove(String id);
}
