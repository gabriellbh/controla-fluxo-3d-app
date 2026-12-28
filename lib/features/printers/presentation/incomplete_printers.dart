import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/records.dart';
import '../domain/printer_repository.dart';
import 'printers_area.dart';

/// Quantas faltam completar. Falha não mostra erro: fica sem número.
class IncompletePrintersCubit extends Cubit<int?> {
  IncompletePrintersCubit(this._repository, RecordChanges changes)
    : super(null) {
    _changes = changes.of('printer').listen((_) => unawaited(load()));
  }

  final PrinterRepository _repository;
  late final StreamSubscription<RecordChange> _changes;
  int _request = 0;

  Future<void> load() async {
    final request = ++_request;
    int? count;
    try {
      count = await _repository.countIncomplete();
    } on Object {
      count = null;
    }
    if (!isClosed && request == _request) emit(count);
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

/// Segunda linha de "Impressoras" em "Mais".
class IncompletePrintersSummary extends StatefulWidget {
  const IncompletePrintersSummary({required this.deps, super.key});

  final PrintersDeps deps;

  @override
  State<IncompletePrintersSummary> createState() =>
      _IncompletePrintersSummaryState();
}

class _IncompletePrintersSummaryState extends State<IncompletePrintersSummary> {
  late final _cubit = IncompletePrintersCubit(
    widget.deps.printers,
    widget.deps.changes,
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder(
    bloc: _cubit,
    builder: (context, int? count) => Text(switch (count) {
      null || 0 => 'Potência e depreciação',
      1 => '1 cadastro incompleto',
      _ => '$count cadastros incompletos',
    }),
  );
}
