const pageSize = 20;

final class PageResult<T> {
  const PageResult(this.items, this.total);

  final List<T> items;
  final int total;
}

/// Filtros de uma lista. A ordenação pode vir junto, sem contar como ativa.
abstract interface class ListFilters {
  int get activeCount;

  /// Como "Aprovada, na Shopee".
  String get summary;
}

/// O que a lista pede ao repositório.
typedef ListQuery<F> = ({int page, int size, String search, F filters});

/// Leitura interrompida por quem a pediu. Não é falha.
final class ReadCancelled implements Exception {
  const ReadCancelled();
}
