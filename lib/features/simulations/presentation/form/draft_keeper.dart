import 'dart:async';

import '../../../../core/draft_store.dart';

/// Guarda o rascunho 800 ms depois da última alteração. Depois de salvar ou
/// descartar, nenhuma gravação atrasada o recria.
class DraftKeeper {
  DraftKeeper({
    required this._store,
    required this._account,
    this._stored = false,
  }) : _owner = _account();

  static const delay = Duration(milliseconds: 800);

  final DraftStore _store;
  final String? Function() _account;

  /// A conta que abriu o formulário: depois da saída, nada é gravado.
  final String? _owner;

  /// Há um arquivo deste formulário.
  bool _stored;
  bool _done = false;
  Timer? _timer;
  Map<String, Object?> Function()? _pending;

  /// [dirty] falso: voltou ao que era, e o rascunho deixa de existir.
  void changed(Map<String, Object?> Function() data, {required bool dirty}) {
    if (_done) return;
    _timer?.cancel();
    if (dirty) {
      _pending = data;
      _timer = Timer(delay, flush);
    } else {
      _pending = null;
      if (_stored) unawaited(_delete());
    }
  }

  /// Grava agora o que espera. `false`: não foi possível.
  Future<bool> flush() async {
    _timer?.cancel();
    final data = _pending;
    final owner = _owner;
    if (_done || data == null || owner == null || _account() != owner) {
      return true;
    }
    try {
      _stored = true;
      await _store.write(owner, DraftKind.simulation, data());
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> discard() async {
    _done = true;
    _timer?.cancel();
    await _delete();
  }

  /// A saída guardando: nada mais é gravado depois.
  Future<bool> keep() async {
    final kept = await flush();
    if (kept) _done = true;
    return kept;
  }

  void dispose() => _timer?.cancel();

  Future<void> _delete() async {
    final owner = _owner;
    _stored = false;
    if (owner == null) return;
    try {
      await _store.delete(owner, DraftKind.simulation);
    } on Object {
      // Sobra um rascunho velho, que a pessoa pode descartar.
    }
  }
}
