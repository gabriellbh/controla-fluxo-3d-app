const pageSize = 20;

final class PageResult<T> {
  const PageResult(this.items, this.total);

  final List<T> items;
  final int total;
}

/// Leitura interrompida por quem a pediu. Não é falha.
final class ReadCancelled implements Exception {
  const ReadCancelled();
}
