import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_error.dart';
import '../domain/connection_repository.dart';

enum ConnectionStatus { checking, connected, unavailable, outdated }

class ConnectionCubit extends Cubit<ConnectionStatus> {
  ConnectionCubit(this._repository) : super(ConnectionStatus.checking);

  final ConnectionRepository _repository;
  bool _running = false;

  Future<void> check() async {
    if (_running) return;
    _running = true;
    emit(ConnectionStatus.checking);
    var result = ConnectionStatus.connected;
    try {
      await _repository.check();
    } on AppError catch (error) {
      result = error.code == AppErrorCode.outdatedDatabase
          ? ConnectionStatus.outdated
          : ConnectionStatus.unavailable;
    }
    _running = false;
    if (!isClosed) emit(result);
  }
}
