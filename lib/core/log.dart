import 'dart:developer' as developer;

import 'errors/app_error.dart';

/// Log do aplicativo. Sem [verbose] (produção), só operação e código.
final class AppLog {
  AppLog({required this.verbose, void Function(String)? sink})
    : _sink = sink ?? ((line) => developer.log(line, name: 'app'));

  final bool verbose;
  final void Function(String) _sink;

  void failure(String operation, AppError error) {
    final cause = verbose && error.cause != null ? ' (${error.cause})' : '';
    _sink('$operation failed: ${error.code.name}$cause');
  }
}
