import '../../../core/errors/app_error.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/settings.dart';
import '../domain/settings_repository.dart';
import 'settings_datasource.dart';
import 'settings_dto.dart';

const settingsEntity = 'settings';

final class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._source, this._changes, this._signals);

  final SettingsDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<Settings> get() => guardRead(_signals, () async {
    final row = await _source.find();
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toSettings(row);
  });

  @override
  Future<void> saveEnergy(RecordTarget target, EnergyInput input) =>
      _save(target, energyValues(input));

  @override
  Future<void> saveMaintenance(RecordTarget target, MaintenanceInput input) =>
      _save(target, maintenanceValues(input));

  @override
  Future<void> saveLabor(RecordTarget target, LaborInput input) =>
      _save(target, laborValues(input));

  @override
  Future<void> saveProduction(RecordTarget target, ProductionInput input) =>
      _save(target, productionValues(input));

  Future<void> _save(RecordTarget target, Map<String, Object?> values) async {
    await guardWrite(
      _signals,
      () => _source.patch(target.id, target.version, values),
    );
    _changes.publish(settingsEntity, target.id);
  }
}
