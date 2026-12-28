/// Rascunho guardado no aparelho, por conta. Só simulação e venda (RN-M003-06).
enum DraftKind { simulation, sale }

abstract interface class DraftStore {
  Future<Map<String, Object?>?> read(String account, DraftKind kind);

  Future<void> write(String account, DraftKind kind, Map<String, Object?> data);

  Future<void> delete(String account, DraftKind kind);

  Future<bool> exists(String account, DraftKind kind);
}
