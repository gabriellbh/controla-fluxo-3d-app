import 'dart:convert';
import 'dart:io';

import '../../core/draft_store.dart';

/// Formato do arquivo. Mudou de forma incompatível: subir o número, e o antigo
/// é descartado.
const _version = 1;

/// Um JSON por conta e tipo, na área privada do aplicativo (DA11).
final class FileDraftStore implements DraftStore {
  FileDraftStore({required this._directory});

  final Future<Directory> Function() _directory;

  /// Uma operação por vez: a gravação automática não pode se atropelar.
  Future<void> _queue = Future.value();

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<Directory> _root() async =>
      Directory('${(await _directory()).path}/drafts');

  Future<File> _file(String account, DraftKind kind) async =>
      File('${(await _root()).path}/$account/${kind.name}.json');

  @override
  Future<Map<String, Object?>?> read(String account, DraftKind kind) =>
      _serial(() async {
        final file = await _file(account, kind);
        if (!await file.exists()) return null;
        try {
          if (jsonDecode(await file.readAsString()) case {
            'version': _version,
            'data': final Map<String, Object?> data,
          }) {
            return data;
          }
        } on Object {
          // Ilegível: descartado abaixo.
        }
        await file.delete();
        return null;
      });

  @override
  Future<void> write(
    String account,
    DraftKind kind,
    Map<String, Object?> data,
  ) => _serial(() async {
    final file = await _file(account, kind);
    await file.parent.create(recursive: true);
    // Interrompida no meio, o rascunho anterior continua inteiro.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({'version': _version, 'data': data}),
      flush: true,
    );
    await temporary.rename(file.path);
  });

  @override
  Future<void> delete(String account, DraftKind kind) => _serial(() async {
    final file = await _file(account, kind);
    if (await file.exists()) await file.delete();
  });

  @override
  Future<bool> exists(String account, DraftKind kind) async =>
      await read(account, kind) != null;

  /// Sair e perder o acesso apagam tudo (RN-M002-03).
  Future<void> clear() => _serial(() async {
    final root = await _root();
    if (await root.exists()) await root.delete(recursive: true);
  });
}
