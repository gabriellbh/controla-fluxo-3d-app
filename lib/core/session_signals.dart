import 'dart:async';

/// Por onde os repositórios avisam que uma operação achou a sessão expirada
/// (`AppErrorCode.sessionExpired`).
final class SessionSignals {
  final _expired = StreamController<void>.broadcast();

  Stream<void> get onExpired => _expired.stream;

  void expired() => _expired.add(null);
}
