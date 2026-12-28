import '../domain/printer_rules.dart';

const _names = {
  MissingField.purchasePrice: 'valor de aquisição',
  MissingField.lifespanHours: 'vida útil',
  MissingField.defaultPower: 'potência padrão',
};

/// Como "Falta valor de aquisição e vida útil".
String missingText(List<MissingField> missing) {
  final names = [for (final field in missing) _names[field]!];
  final last = names.removeLast();
  return 'Falta ${names.isEmpty ? last : '${names.join(', ')} e $last'}';
}
