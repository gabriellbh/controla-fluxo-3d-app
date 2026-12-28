import 'dart:async';

/// Por onde a camada de rede avisa se o Supabase respondeu.
final class NetworkSignals {
  final _reached = StreamController<bool>.broadcast();

  Stream<bool> get reached => _reached.stream;

  void report({required bool reached}) => _reached.add(reached);
}
