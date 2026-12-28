import '../../core/errors/app_error.dart';

/// Como terminou uma ação: sem [error], deu certo.
typedef ActionResult = ({AppErrorCode? error});

/// Uma ação por vez sobre o registro aberto (RN-M003-03).
mixin SingleAction {
  bool _busy = false;

  /// `null` quando já há uma ação em andamento.
  Future<ActionResult?> act(Future<void> Function() action) async {
    if (_busy) return null;
    _busy = true;
    try {
      await action();
      return (error: null);
    } on AppError catch (error) {
      return (error: error.code);
    } finally {
      _busy = false;
    }
  }
}
