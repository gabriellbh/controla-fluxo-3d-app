import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/log.dart';
import '../features/connection/data/health_connection_repository.dart';
import '../features/connection/domain/connection_repository.dart';
import '../infrastructure/http/timeout_client.dart';
import '../infrastructure/supabase/supabase_module.dart';
import 'env.dart';
import 'injection.config.dart';

final getIt = GetIt.instance;

@InjectableInit(ignoreUnregisteredTypes: [AppEnv])
void configureDependencies(AppEnv env) {
  getIt.registerSingleton<AppEnv>(env);
  getIt.init();
}

@module
abstract class AppModule {
  @lazySingleton
  http.Client httpClient() => TimeoutClient(http.Client());

  @lazySingleton
  AppLog log(AppEnv env) => AppLog(verbose: !env.isProduction);

  @lazySingleton
  SupabaseClient supabase(AppEnv env, http.Client client) =>
      buildSupabaseClient(
        url: env.supabaseUrl,
        publishableKey: env.publishableKey,
        httpClient: client,
      );

  @lazySingleton
  ConnectionRepository connection(AppEnv env, http.Client client, AppLog log) =>
      HealthConnectionRepository(
        client,
        supabaseUrl: env.supabaseUrl,
        publishableKey: env.publishableKey,
        log: log,
      );
}
