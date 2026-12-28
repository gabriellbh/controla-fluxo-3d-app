import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/log.dart';
import '../features/auth/data/auth_datasource.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/connection/data/health_connection_repository.dart';
import '../features/connection/domain/connection_repository.dart';
import '../infrastructure/http/timeout_client.dart';
import '../infrastructure/session/secure_session_storage.dart';
import '../infrastructure/supabase/revocation_detector.dart';
import '../infrastructure/supabase/supabase_module.dart';
import 'env.dart';
import 'injection.config.dart';

final getIt = GetIt.instance;

@InjectableInit(ignoreUnregisteredTypes: [AppEnv])
Future<void> configureDependencies(AppEnv env) async {
  getIt.registerSingleton<AppEnv>(env);
  await getIt.init();
}

@module
abstract class AppModule {
  @lazySingleton
  http.Client httpClient() => TimeoutClient(http.Client());

  @lazySingleton
  AppLog log(AppEnv env) => AppLog(verbose: !env.isProduction);

  @lazySingleton
  SecureSessionStorage sessionStorage() => SecureSessionStorage();

  @lazySingleton
  RevocationDetector revocation(http.Client client) =>
      RevocationDetector(client);

  @preResolve
  @lazySingleton
  Future<SupabaseClient> supabase(
    AppEnv env,
    RevocationDetector client,
    SecureSessionStorage storage,
  ) => startSupabase(
    url: env.supabaseUrl,
    publishableKey: env.publishableKey,
    httpClient: client,
    storage: storage,
  );

  @lazySingleton
  AuthRepository auth(SupabaseClient client, RevocationDetector revocation) =>
      AuthRepositoryImpl(AuthDatasource(client), revocation);

  @lazySingleton
  ConnectionRepository connection(AppEnv env, http.Client client, AppLog log) =>
      HealthConnectionRepository(
        client,
        supabaseUrl: env.supabaseUrl,
        publishableKey: env.publishableKey,
        log: log,
      );
}
