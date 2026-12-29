import '../../channels/domain/channel.dart';
import '../../channels/domain/channel_repository.dart';
import '../../materials/domain/material_type.dart';
import '../../materials/domain/material_type_repository.dart';
import '../../materials/domain/roll.dart';
import '../../materials/domain/roll_repository.dart';
import '../../printers/domain/printer.dart';
import '../../printers/domain/printer_repository.dart';
import '../../settings/domain/settings.dart';
import '../../settings/domain/settings_repository.dart';
import 'simulation.dart';

/// Lê, em paralelo, os cadastros e os parâmetros que o cálculo usa (DA1).
final class LoadSources {
  LoadSources({
    required this._printers,
    required this._types,
    required this._rolls,
    required this._channels,
    required this._settings,
  });

  final PrinterRepository _printers;
  final MaterialTypeRepository _types;
  final RollRepository _rolls;
  final ChannelRepository _channels;
  final SettingsRepository _settings;

  Future<SimulationSources> call() async {
    final read = await Future.wait<Object>([
      _printers.listActive(),
      _types.listWithCosts(),
      _rolls.listActive(),
      _channels.listActive(),
      _settings.get(),
    ]);
    return SimulationSources(
      printers: read[0] as List<PrinterOption>,
      materialTypes: read[1] as List<MaterialTypeSummary>,
      rolls: read[2] as List<RollOption>,
      channels: read[3] as List<ChannelSummary>,
      settings: read[4] as Settings,
    );
  }
}
