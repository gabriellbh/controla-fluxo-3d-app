// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:controla_fluxo_3d/app/env.dart' as _i574;
import 'package:controla_fluxo_3d/app/injection.dart' as _i369;
import 'package:controla_fluxo_3d/core/log.dart' as _i246;
import 'package:controla_fluxo_3d/features/connection/domain/connection_repository.dart'
    as _i156;
import 'package:controla_fluxo_3d/infrastructure/session/secure_session_storage.dart'
    as _i124;
import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:supabase_flutter/supabase_flutter.dart' as _i454;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final appModule = _$AppModule();
    gh.lazySingleton<_i519.Client>(() => appModule.httpClient());
    gh.lazySingleton<_i124.SecureSessionStorage>(
      () => appModule.sessionStorage(),
    );
    gh.lazySingleton<_i246.AppLog>(() => appModule.log(gh<_i574.AppEnv>()));
    gh.lazySingleton<_i156.ConnectionRepository>(
      () => appModule.connection(
        gh<_i574.AppEnv>(),
        gh<_i519.Client>(),
        gh<_i246.AppLog>(),
      ),
    );
    await gh.lazySingletonAsync<_i454.SupabaseClient>(
      () => appModule.supabase(
        gh<_i574.AppEnv>(),
        gh<_i519.Client>(),
        gh<_i124.SecureSessionStorage>(),
      ),
      preResolve: true,
    );
    return this;
  }
}

class _$AppModule extends _i369.AppModule {}
