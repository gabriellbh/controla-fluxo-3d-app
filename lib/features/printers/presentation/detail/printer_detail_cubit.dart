import 'dart:async';

import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../materials/domain/material_type.dart';
import '../../../materials/domain/material_type_repository.dart';
import '../../../settings/domain/settings.dart';
import '../../../settings/domain/settings_repository.dart';
import '../../domain/printer.dart';
import '../../domain/printer_repository.dart';

typedef PrinterDetail = ({
  Printer printer,
  List<MaterialTypeOption> types,

  /// Informação de apoio: `null` quando não pôde ser lida (RN-M006-01).
  MaintenanceInput? maintenance,
});

/// Uma impressora aberta, com os tipos que existem e a manutenção geral. Relê
/// também quando um tipo ou os parâmetros mudam.
class PrinterDetailCubit extends RecordDetailCubit<PrinterDetail>
    with SingleAction {
  PrinterDetailCubit({
    required super.id,
    required this._printers,
    required MaterialTypeRepository types,
    required SettingsRepository settings,
    required RecordChanges changes,
  }) : super(
         read: () async {
           final printer = await _printers.find(id);
           return (
             printer: printer,
             types: await types.options(),
             maintenance: await _maintenance(settings),
           );
         },
         changes: changes,
         entity: 'printer',
       ) {
    _typeChanges = changes
        .of('materialType')
        .listen((_) => unawaited(refresh()));
    _settingsChanges = changes
        .of('settings')
        .listen((_) => unawaited(refresh()));
  }

  /// A falha não impede o detalhe de abrir (DA14).
  static Future<MaintenanceInput?> _maintenance(
    SettingsRepository settings,
  ) async {
    try {
      return (await settings.get()).maintenance;
    } on AppError {
      return null;
    }
  }

  final PrinterRepository _printers;
  late final StreamSubscription<RecordChange> _typeChanges;
  late final StreamSubscription<RecordChange> _settingsChanges;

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
    await _settingsChanges.cancel();
    return super.close();
  }
}
