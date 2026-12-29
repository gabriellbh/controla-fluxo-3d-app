import '../../../core/records.dart';
import 'settings.dart';

/// Toda falha sai como `AppError`. Cada gravação altera só a própria
/// categoria.
abstract interface class SettingsRepository {
  /// `notFound` quando a linha não é visível: conta desativada.
  Future<Settings> get();

  Future<void> saveEnergy(RecordTarget target, EnergyInput input);

  Future<void> saveMaintenance(RecordTarget target, MaintenanceInput input);

  Future<void> saveLabor(RecordTarget target, LaborInput input);

  Future<void> saveProduction(RecordTarget target, ProductionInput input);
}
