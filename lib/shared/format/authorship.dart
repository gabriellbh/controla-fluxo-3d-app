import '../../core/records.dart';
import 'formats.dart';

/// Quem cadastrou e, se houve alteração, quem atualizou.
String formatAuthorship(RecordInfo info) {
  String line(String verb, String? who, String at) =>
      '$verb ${who == null ? '' : 'por $who '}em ${formatDate(at)}';
  return [
    line('Cadastrado', info.createdBy, info.createdAt),
    if (info.version > 1) line('Atualizado', info.updatedBy, info.updatedAt),
  ].join('\n');
}
