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
import 'package:controla_fluxo_3d/core/draft_store.dart' as _i170;
import 'package:controla_fluxo_3d/core/log.dart' as _i246;
import 'package:controla_fluxo_3d/core/network_signals.dart' as _i295;
import 'package:controla_fluxo_3d/core/open_forms.dart' as _i984;
import 'package:controla_fluxo_3d/core/records.dart' as _i884;
import 'package:controla_fluxo_3d/core/session_signals.dart' as _i507;
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart'
    as _i447;
import 'package:controla_fluxo_3d/features/auth/domain/check_access.dart'
    as _i401;
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart'
    as _i1030;
import 'package:controla_fluxo_3d/features/channels/domain/channel_repository.dart'
    as _i360;
import 'package:controla_fluxo_3d/features/connection/domain/connection_repository.dart'
    as _i156;
import 'package:controla_fluxo_3d/features/materials/domain/material_type_repository.dart'
    as _i386;
import 'package:controla_fluxo_3d/features/materials/domain/roll_repository.dart'
    as _i270;
import 'package:controla_fluxo_3d/features/printers/domain/printer_repository.dart'
    as _i871;
import 'package:controla_fluxo_3d/features/products/domain/category_repository.dart'
    as _i82;
import 'package:controla_fluxo_3d/features/products/domain/photo.dart' as _i694;
import 'package:controla_fluxo_3d/features/products/domain/photo_cache.dart'
    as _i121;
import 'package:controla_fluxo_3d/features/products/domain/product_repository.dart'
    as _i795;
import 'package:controla_fluxo_3d/features/products/domain/save_product.dart'
    as _i797;
import 'package:controla_fluxo_3d/features/settings/domain/settings_repository.dart'
    as _i802;
import 'package:controla_fluxo_3d/features/simulations/domain/simulation_repository.dart'
    as _i199;
import 'package:controla_fluxo_3d/infrastructure/session/local_data.dart'
    as _i1042;
import 'package:controla_fluxo_3d/infrastructure/session/secure_session_storage.dart'
    as _i124;
import 'package:controla_fluxo_3d/infrastructure/supabase/revocation_detector.dart'
    as _i50;
import 'package:controla_fluxo_3d/shared/connection/connection_status_cubit.dart'
    as _i935;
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
    gh.lazySingleton<_i295.NetworkSignals>(() => appModule.networkSignals());
    gh.lazySingleton<_i124.SecureSessionStorage>(
      () => appModule.sessionStorage(),
    );
    gh.lazySingleton<_i507.SessionSignals>(() => appModule.sessionSignals());
    gh.lazySingleton<_i984.OpenForms>(() => appModule.openForms());
    gh.lazySingleton<_i1042.LocalData>(() => appModule.localData());
    gh.lazySingleton<_i884.RecordChanges>(() => appModule.recordChanges());
    gh.lazySingleton<_i694.PhotoSource>(() => appModule.photoSource());
    gh.lazySingleton<_i694.PhotoCodec>(() => appModule.photoCodec());
    gh.lazySingleton<_i170.DraftStore>(
      () => appModule.drafts(gh<_i1042.LocalData>()),
    );
    gh.lazySingleton<_i246.AppLog>(() => appModule.log(gh<_i574.AppEnv>()));
    gh.lazySingleton<_i519.Client>(
      () => appModule.httpClient(gh<_i295.NetworkSignals>()),
    );
    gh.lazySingleton<_i935.ConnectionStatusCubit>(
      () => appModule.connectionStatus(gh<_i295.NetworkSignals>()),
    );
    gh.lazySingleton<_i50.RevocationDetector>(
      () => appModule.revocation(gh<_i519.Client>()),
    );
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
        gh<_i50.RevocationDetector>(),
        gh<_i124.SecureSessionStorage>(),
      ),
      preResolve: true,
    );
    gh.lazySingleton<_i447.AuthRepository>(
      () => appModule.auth(
        gh<_i454.SupabaseClient>(),
        gh<_i50.RevocationDetector>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i386.MaterialTypeRepository>(
      () => appModule.materialTypes(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i270.RollRepository>(
      () => appModule.rolls(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i871.PrinterRepository>(
      () => appModule.printers(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i360.ChannelRepository>(
      () => appModule.channels(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i802.SettingsRepository>(
      () => appModule.settings(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i199.SimulationRepository>(
      () => appModule.simulations(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i795.ProductRepository>(
      () => appModule.products(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i82.CategoryRepository>(
      () => appModule.categories(
        gh<_i454.SupabaseClient>(),
        gh<_i884.RecordChanges>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i694.PhotoRepository>(
      () => appModule.photos(
        gh<_i454.SupabaseClient>(),
        gh<_i507.SessionSignals>(),
      ),
    );
    gh.lazySingleton<_i121.PhotoCache>(
      () => appModule.photoCache(gh<_i694.PhotoRepository>()),
    );
    gh.lazySingleton<_i401.CheckAccess>(
      () => appModule.checkAccess(gh<_i447.AuthRepository>()),
    );
    gh.lazySingleton<_i1030.SessionCubit>(
      () => appModule.session(
        gh<_i447.AuthRepository>(),
        gh<_i401.CheckAccess>(),
        gh<_i507.SessionSignals>(),
        gh<_i984.OpenForms>(),
        gh<_i1042.LocalData>(),
      ),
    );
    gh.lazySingleton<_i797.SaveProduct>(
      () => appModule.saveProduct(
        gh<_i694.PhotoRepository>(),
        gh<_i121.PhotoCache>(),
      ),
    );
    return this;
  }
}

class _$AppModule extends _i369.AppModule {}
