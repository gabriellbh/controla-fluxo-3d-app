/// Identidade dos registros.
library;

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Um endereço com outra coisa no lugar do `id` nem chega ao banco.
bool isRecordId(String text) => _uuid.hasMatch(text);
