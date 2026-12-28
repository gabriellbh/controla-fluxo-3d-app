import 'dart:io';

import 'package:flutter/painting.dart';

/// Tudo o que sair ou perder o acesso apaga do aparelho (RN-M002-03). Cada
/// spec registra o que guardar.
final class LocalData {
  LocalData({required this._temporaryDirectory});

  final Future<Directory> Function() _temporaryDirectory;
  final _cleaners = <Future<void> Function()>[];

  void register(Future<void> Function() cleaner) => _cleaners.add(cleaner);

  /// Uma falha não impede a saída nem as outras limpezas.
  Future<void> clear() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    for (final cleaner in [_clearTemporary, ..._cleaners]) {
      try {
        await cleaner();
      } on Object {
        // Segue para a próxima.
      }
    }
  }

  Future<void> _clearTemporary() async {
    final directory = await _temporaryDirectory();
    await for (final entry in directory.list()) {
      try {
        await entry.delete(recursive: true);
      } on FileSystemException {
        // Arquivo em uso ou já apagado.
      }
    }
  }
}
