import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Verdadeiro quando está sem conexão: sem interface de rede, ou o último
/// pedido não chegou ao Supabase.
class ConnectionStatusCubit extends Cubit<bool> {
  ConnectionStatusCubit({
    required Stream<bool> interface,
    required Stream<bool> reached,
  }) : super(false) {
    _subscriptions = [
      interface.listen((up) {
        // A rede voltou: o que falhou antes já não vale.
        if (up && !_interface) _reached = true;
        _interface = up;
        _update();
      }),
      reached.listen((value) {
        _reached = value;
        _update();
      }),
    ];
  }

  late final List<StreamSubscription<bool>> _subscriptions;
  bool _interface = true;
  bool _reached = true;

  void _update() => emit(!_interface || !_reached);

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
