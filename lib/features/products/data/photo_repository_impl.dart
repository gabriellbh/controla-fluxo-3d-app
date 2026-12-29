import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/photo.dart';

const photoBucket = 'product-photos';

/// Arquivos no bucket privado, lidos com a sessão.
final class PhotoRepositoryImpl implements PhotoRepository {
  PhotoRepositoryImpl(this._client, this._signals);

  final SupabaseClient _client;
  final SessionSignals _signals;

  @override
  Future<Uint8List> download(String photoId, PhotoSize size) => guardRead(
    _signals,
    () => _client.storage.from(photoBucket).download(photoPath(photoId, size)),
  );

  @override
  Future<void> upload(String photoId, PreparedPhoto photo) async {
    for (final (size, bytes) in [
      (PhotoSize.thumb, photo.thumb),
      (PhotoSize.full, photo.full),
    ]) {
      await guardWrite(
        _signals,
        () => _client.storage
            .from(photoBucket)
            .uploadBinary(
              photoPath(photoId, size),
              bytes,
              // Como o web: o conteúdo de um `photo_id` nunca muda, e o cache
              // é o do aplicativo.
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                cacheControl: '0',
              ),
            ),
      );
    }
  }

  @override
  Future<void> remove(String photoId) => guardWrite(
    _signals,
    () => _client.storage.from(photoBucket).remove([
      for (final size in PhotoSize.values) photoPath(photoId, size),
    ]),
    op: Operation.delete,
  );
}
