import 'package:connectivity_plus/connectivity_plus.dart';

bool _up(List<ConnectivityResult> results) =>
    results.any((result) => result != ConnectivityResult.none);

/// Se o aparelho tem alguma interface de rede, agora e a cada mudança. Uma
/// falha do plugin é ignorada: a resposta do Supabase continua valendo.
Stream<bool> watchNetworkInterface([Connectivity? connectivity]) async* {
  final source = connectivity ?? Connectivity();
  try {
    yield _up(await source.checkConnectivity());
  } on Object {
    // Sem o estado inicial, espera a primeira mudança.
  }
  yield* source.onConnectivityChanged.map(_up).handleError((Object _) {});
}
