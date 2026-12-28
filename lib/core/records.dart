/// Identidade dos registros e aviso de mudança.
library;

import 'dart:async';

typedef RecordChange = ({String entity, String id});

/// Quem grava publica aqui depois da confirmação; listas e detalhes abertos
/// escutam e releem (DA7).
final class RecordChanges {
  final _changes = StreamController<RecordChange>.broadcast();

  Stream<RecordChange> of(String entity) =>
      _changes.stream.where((change) => change.entity == entity);

  void publish(String entity, String id) =>
      _changes.add((entity: entity, id: id));
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Um endereço com outra coisa no lugar do `id` nem chega ao banco.
bool isRecordId(String text) => _uuid.hasMatch(text);
