/// Identidade dos registros e aviso de mudança.
library;

import 'dart:async';

typedef RecordChange = ({String entity, String id});

/// `id` e versão do registro como estavam ao abrir (RN-M003-02).
typedef RecordTarget = ({String id, int version});

/// Versão e autoria de um registro aberto. Instantes como o banco os envia.
final class RecordInfo {
  const RecordInfo({
    required this.id,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  final String id;
  final int version;
  final String createdAt;
  final String updatedAt;
  final String? createdBy;
  final String? updatedBy;

  RecordTarget get target => (id: id, version: version);
}

/// Quem grava publica aqui depois da confirmação; listas e detalhes abertos
/// escutam e releem (DA7).
/// Um item oferecido como filtro, arquivado ou não.
typedef ArchivableOption = ({String id, String name, bool isArchived});

final class RecordChanges {
  final _changes = StreamController<RecordChange>.broadcast();

  Stream<RecordChange> of(String entity) =>
      _changes.stream.where((change) => change.entity == entity);

  void publish(String entity, String id) =>
      _changes.add((entity: entity, id: id));

  /// Mudança em mais de um registro: quem mostra qualquer um relê.
  void publishAll(String entity) => publish(entity, '');
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Um endereço com outra coisa no lugar do `id` nem chega ao banco.
bool isRecordId(String text) => _uuid.hasMatch(text);
