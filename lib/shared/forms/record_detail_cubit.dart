import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_error.dart';
import '../../core/records.dart';

enum DetailStatus { loading, ready, refreshing, failed, missing }

final class RecordDetailState<T> {
  const RecordDetailState({
    this.status = DetailStatus.loading,
    this.record,
    this.error,
  });

  final DetailStatus status;
  final T? record;
  final AppErrorCode? error;
}

/// Um registro aberto. Relê quando ele muda (DA7).
class RecordDetailCubit<T> extends Cubit<RecordDetailState<T>> {
  RecordDetailCubit({
    required this._read,
    required String id,
    RecordChanges? changes,
    String? entity,
  }) : super(const RecordDetailState()) {
    if (changes != null && entity != null) {
      _changes = changes
          .of(entity)
          .where((change) => change.id == id || change.id.isEmpty)
          .listen((_) => unawaited(refresh()));
    }
  }

  final Future<T> Function() _read;
  StreamSubscription<RecordChange>? _changes;
  int _request = 0;

  /// Primeira leitura, nova tentativa e releitura: o registro já lido continua
  /// na tela.
  Future<void> refresh() async {
    final request = ++_request;
    final record = state.record;
    emit(
      RecordDetailState(
        status: record == null ? DetailStatus.loading : DetailStatus.refreshing,
        record: record,
      ),
    );
    try {
      final result = await _read();
      if (isClosed || request != _request) return;
      emit(RecordDetailState(status: DetailStatus.ready, record: result));
    } on Object catch (cause) {
      if (isClosed || request != _request) return;
      final code = cause is AppError ? cause.code : AppErrorCode.unknown;
      emit(
        code == AppErrorCode.notFound
            ? const RecordDetailState(status: DetailStatus.missing)
            : RecordDetailState(
                status: DetailStatus.failed,
                record: record,
                error: code,
              ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
