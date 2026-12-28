import '../../core/decimal.dart';
import '../../core/errors/app_error.dart';
import '../../core/records.dart';
import '../../shared/forms/record_form_cubit.dart';

/// Registro de amostra: um campo de cada tipo.
typedef SampleValues = ({
  String name,
  ParseResult price,
  ParseResult weight,
  String? purchased,
  String hours,
  String minutes,
});

const sampleEntity = 'sample';
const sampleId = '00000000-0000-4000-8000-000000000001';

/// O que o próximo envio encontra.
enum SampleFault {
  none('Grava'),
  offline('Sem rede'),
  unknown('Resposta perdida'),
  duplicate('Nome repetido');

  const SampleFault(this.label);

  final String label;
}

/// Repositório falso, em memória, que simula o que o banco responderia. Só no
/// desenvolvimento e nos testes.
class SampleRepository {
  SampleRepository(this.changes);

  final RecordChanges changes;
  SampleFault fault = SampleFault.none;
  Duration delay = Duration.zero;
  int saves = 0;

  SampleValues? record = (
    name: 'PLA preto',
    price: const ParsedDecimal(null),
    weight: const ParsedDecimal(null),
    purchased: '2026-12-23',
    hours: '5',
    minutes: '30',
  );
  int version = 1;

  static SampleValues get empty => (
    name: '',
    price: const ParsedDecimal(null),
    weight: const ParsedDecimal(null),
    purchased: null,
    hours: '',
    minutes: '',
  );

  Future<(SampleValues, RecordTarget)> read() async {
    await Future<void>.delayed(delay);
    final current = record;
    if (current == null) throw const AppError(AppErrorCode.notFound);
    return (current, (id: sampleId, version: version));
  }

  Future<String> save(SampleValues values, RecordTarget? target) async {
    saves++;
    await Future<void>.delayed(delay);
    switch (fault) {
      case SampleFault.offline:
        throw const AppError(AppErrorCode.unavailable);
      case SampleFault.unknown:
        throw const AppError(AppErrorCode.unknownResult);
      case SampleFault.duplicate:
        throw const AppError(AppErrorCode.duplicate);
      case SampleFault.none:
        break;
    }
    // Zero linhas: existe é conflito, não existe foi excluído.
    if (target != null) {
      if (record == null) throw const AppError(AppErrorCode.notFound);
      if (target.version != version) {
        throw const AppError(AppErrorCode.conflict);
      }
    }
    record = values;
    version++;
    changes.publish(sampleEntity, sampleId);
    return sampleId;
  }

  /// Como se o sistema web tivesse alterado o registro.
  void changeElsewhere() {
    final current = record;
    if (current == null) return;
    record = (
      name: '${current.name} (web)',
      price: current.price,
      weight: current.weight,
      purchased: current.purchased,
      hours: current.hours,
      minutes: current.minutes,
    );
    version++;
  }

  void deleteElsewhere() => record = null;
}
