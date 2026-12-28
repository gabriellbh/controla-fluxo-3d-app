import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/shared/forms/record_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final changes = RecordChanges();
  var value = 'um';
  Object? failure;

  RecordDetailCubit<String> build() => RecordDetailCubit(
    read: () async {
      if (failure case final error?) throw error;
      return value;
    },
    id: 'a',
    changes: changes,
    entity: 'item',
  );

  setUp(() {
    value = 'um';
    failure = null;
  });

  test('DA7: relê quando o próprio registro muda', () async {
    final cubit = build();
    await cubit.refresh();
    value = 'dois';
    changes.publish('item', 'b');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.record, 'um');

    changes.publish('item', 'a');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.record, 'dois');
    await cubit.close();
  });

  test('RF-M003-05: excluído fica como inexistente', () async {
    final cubit = build();
    await cubit.refresh();
    failure = const AppError(AppErrorCode.notFound);
    await cubit.refresh();
    expect(cubit.state.status, DetailStatus.missing);
    expect(cubit.state.record, isNull);
  });

  test('RF-M003-19: falha ao atualizar mantém o que foi lido', () async {
    final cubit = build();
    await cubit.refresh();
    failure = const AppError(AppErrorCode.unavailable);
    await cubit.refresh();
    expect(cubit.state.status, DetailStatus.failed);
    expect(cubit.state.record, 'um');
  });
}
