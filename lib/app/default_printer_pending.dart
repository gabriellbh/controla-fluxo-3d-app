/// Pendência da impressora padrão em "Falta configurar". Fica em `app/`
/// porque `settings` não importa `printers` (DA13).
library;

import '../features/printers/domain/printer_repository.dart';
import '../features/printers/domain/printer_rules.dart';
import '../features/printers/presentation/printer_texts.dart';
import '../features/printers/presentation/printers_area.dart';
import '../features/settings/presentation/settings_area.dart';

PendingCheck defaultPrinterPending(PrinterRepository printers) => () async {
  final printer = await printers.findDefault();
  if (printer == null) return null;
  final missing = missingForSimulation(
    purchasePrice: printer.purchasePrice,
    lifespanHours: printer.lifespanHours,
    defaultPower: printer.defaultPower,
  );
  if (missing.isEmpty) return null;
  final names = missingNames(missing);
  return (
    title: '${names[0].toUpperCase()}${names.substring(1)} da ${printer.name}',
    action: 'Completar',
    location: PrinterRoutes.edit(printer.id, missing.first.name),
  );
};
