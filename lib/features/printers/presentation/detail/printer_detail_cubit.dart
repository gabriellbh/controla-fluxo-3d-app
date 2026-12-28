import 'dart:async';

import '../../../../core/records.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../materials/domain/material_type.dart';
import '../../../materials/domain/material_type_repository.dart';
import '../../domain/printer.dart';
import '../../domain/printer_repository.dart';

typedef PrinterDetail = ({Printer printer, List<MaterialTypeOption> types});

/// Uma impressora aberta, com os tipos que existem. Relê também quando um
/// tipo muda.
class PrinterDetailCubit extends RecordDetailCubit<PrinterDetail>
    with SingleAction {
  PrinterDetailCubit({
    required super.id,
    required this._printers,
    required MaterialTypeRepository types,
    required RecordChanges changes,
  }) : super(
         read: () async {
           final printer = await _printers.find(id);
           return (printer: printer, types: await types.options());
         },
         changes: changes,
         entity: 'printer',
       ) {
    _typeChanges = changes
        .of('materialType')
        .listen((_) => unawaited(refresh()));
  }

  final PrinterRepository _printers;
  late final StreamSubscription<RecordChange> _typeChanges;

  Future<ActionResult?> setDefault(Printer printer) =>
      act(() => _printers.setDefault(printer.info.target));

  Future<ActionResult?> archive(Printer printer) =>
      act(() => _printers.archive(printer.info.target));

  Future<ActionResult?> reactivate(Printer printer) =>
      act(() => _printers.reactivate(printer.info.target));

  Future<ActionResult?> remove(Printer printer) =>
      act(() => _printers.remove(printer.info.id));

  @override
  Future<void> close() async {
    await _typeChanges.cancel();
    return super.close();
  }
}
