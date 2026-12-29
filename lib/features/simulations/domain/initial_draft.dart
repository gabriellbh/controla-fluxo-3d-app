import '../../../core/decimal.dart';
import 'simulation.dart';

/// Primeiro material da simulação mais recente, de qualquer pessoa.
typedef LastMaterial = ({String materialTypeId, String? rollId});

/// Valores iniciais da 008 do web §4, com o material da RN-M008-07.
SimulationDraft initialDraft(SimulationSources sources, LastMaterial? last) {
  final type = sources.materialTypes
      .where((item) => item.id == last?.materialTypeId)
      .firstOrNull;
  final roll = type == null
      ? null
      : sources.rolls
            .where(
              (item) =>
                  item.id == last!.rollId && item.materialTypeId == type.id,
            )
            .firstOrNull;

  return SimulationDraft(
    printerId: sources.printers.where((item) => item.isDefault).firstOrNull?.id,
    pieces: 1,
    printMinutes: null,
    materials: [
      (
        savedLine: null,
        materialTypeId: type?.id,
        rollId: roll?.id,
        weight: null,
      ),
    ],
    preparationMinutes: 0,
    finishingMinutes: 0,
    assemblyMinutes: 0,
    extraCosts: Decimal('0'),
    channelId: sources.channels.where((item) => item.isDefault).firstOrNull?.id,
    unitsPerOrder: 1,
    priceMode: .margin,
  );
}
