import 'dart:async';

import '../../../../core/records.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../materials/domain/material_type.dart';
import '../../../materials/domain/material_type_repository.dart';
import '../../domain/printer.dart';
import '../../domain/printer_repository.dart';

typedef PrinterDetail = ({Printer printer, List<MaterialTypeOption> types});

/// Uma impressora aberta, com os tipos que existem. Relê também quando um
/// tipo muda.
class PrinterDetailCubit extends RecordDetailCubit<PrinterDetail> {
  PrinterDetailCubit({
    required super.id,
    required PrinterRepository printers,
    required MaterialTypeRepository types,
    required RecordChanges changes,
  }) : super(
         read: () async {
           final printer = await printers.find(id);
           return (printer: printer, types: await types.options());
         },
         changes: changes,
         entity: 'printer',
       ) {
    _typeChanges = changes
        .of('materialType')
        .listen((_) => unawaited(refresh()));
  }

  late final StreamSubscription<RecordChange> _typeChanges;

  @override
  Future<void> close() async {
    await _typeChanges.cancel();
    return super.close();
  }
}
