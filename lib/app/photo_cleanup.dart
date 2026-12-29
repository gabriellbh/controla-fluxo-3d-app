import 'dart:async';

import 'package:flutter/painting.dart';

import '../features/auth/presentation/session_cubit.dart';
import '../features/products/domain/photo_cache.dart';

/// Sair da conta ou perder o acesso apaga as fotos (RN-M010-04).
StreamSubscription<SessionState> clearPhotosOnAccountChange(
  SessionCubit session,
  PhotoCache photos,
) {
  var account = session.state.account?.id;
  return session.stream.listen((state) {
    final next = state.account?.id;
    if (next == account) return;
    account = next;
    photos.clear();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });
}
