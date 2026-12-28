import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_repository.dart';

const _at = '2026-12-05T12:00:00+00:00';
const settingsId = '00000000-0000-4000-8000-000000000001';

/// A linha única de parâmetros em memória. Começa vazia, como no banco novo.
class FakeSettings implements SettingsRepository {
  FakeSettings([RecordChanges? changes]) : changes = changes ?? RecordChanges();

  final RecordChanges changes;
  int version = 1;
  EnergyInput energy = (tariff: null, updatedOn: null, notes: null);
  MaintenanceInput maintenance = (
    mode: MaintenanceMode.direct,
    costPerHour: null,
    monthlyBudget: null,
    monthlyHours: null,
  );
  LaborInput labor = (costPerHour: null);
  ProductionInput production = (failureRate: Decimal('0.00'));

  AppErrorCode? failRead;
  AppErrorCode? failWrite;
  int writes = 0;
  int reads = 0;

  /// Tudo preenchido, como no exemplo do design.
  void fill() {
    energy = (
      tariff: Decimal('0.950000'),
      updatedOn: '2026-12-01',
      notes: null,
    );
    maintenance = (
      mode: MaintenanceMode.budget,
      costPerHour: Decimal('0.2500'),
      monthlyBudget: Decimal('60.00'),
      monthlyHours: 300,
    );
    labor = (costPerHour: Decimal('30.00'));
    production = (failureRate: Decimal('5.00'));
  }

  @override
  Future<Settings> get() async {
    reads++;
    final code = failRead;
    if (code != null) throw AppError(code);
    return Settings(
      info: RecordInfo(
        id: settingsId,
        version: version,
        createdAt: _at,
        updatedAt: _at,
        createdBy: 'Ana',
        updatedBy: 'Ana',
      ),
      energy: energy,
      maintenance: maintenance,
      labor: labor,
      production: production,
    );
  }

  void _write(RecordTarget target) {
    writes++;
    final code = failWrite;
    if (code != null) throw AppError(code);
    if (target.version != version) {
      throw const AppError(AppErrorCode.conflict);
    }
    version++;
    changes.publish('settings', settingsId);
  }

  @override
  Future<void> saveEnergy(RecordTarget target, EnergyInput input) async {
    _write(target);
    energy = input;
  }

  @override
  Future<void> saveMaintenance(
    RecordTarget target,
    MaintenanceInput input,
  ) async {
    _write(target);
    maintenance = input;
  }

  @override
  Future<void> saveLabor(RecordTarget target, LaborInput input) async {
    _write(target);
    labor = input;
  }

  @override
  Future<void> saveProduction(
    RecordTarget target,
    ProductionInput input,
  ) async {
    _write(target);
    production = input;
  }
}
