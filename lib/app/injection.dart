import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/draft_store.dart';
import '../core/log.dart';
import '../core/network_signals.dart';
import '../core/open_forms.dart';
import '../core/records.dart';
import '../core/session_signals.dart';
import '../features/auth/data/auth_datasource.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/check_access.dart';
import '../features/auth/presentation/session_cubit.dart';
import '../features/channels/data/channel_datasource.dart';
import '../features/channels/data/channel_repository_impl.dart';
import '../features/channels/domain/channel_repository.dart';
import '../features/connection/data/health_connection_repository.dart';
import '../features/connection/domain/connection_repository.dart';
import '../features/materials/data/material_type_datasource.dart';
import '../features/materials/data/material_type_repository_impl.dart';
import '../features/materials/data/roll_datasource.dart';
import '../features/materials/data/roll_repository_impl.dart';
import '../features/materials/domain/material_type_repository.dart';
import '../features/materials/domain/roll_repository.dart';
import '../features/printers/data/printer_datasource.dart';
import '../features/printers/data/printer_repository_impl.dart';
import '../features/printers/domain/printer_repository.dart';
import '../features/products/data/category_repository_impl.dart';
import '../features/products/data/photo_repository_impl.dart';
import '../features/products/data/product_datasource.dart';
import '../features/products/data/product_repository_impl.dart';
import '../features/products/domain/category_repository.dart';
import '../features/products/domain/photo.dart';
import '../features/products/domain/photo_cache.dart';
import '../features/products/domain/product_repository.dart';
import '../features/products/domain/save_product.dart';
import '../features/settings/data/settings_datasource.dart';
import '../features/settings/data/settings_repository_impl.dart';
import '../features/settings/domain/settings_repository.dart';
import '../features/simulations/data/simulation_datasource.dart';
import '../features/simulations/data/simulation_repository_impl.dart';
import '../features/simulations/domain/simulation_repository.dart';
import '../infrastructure/connection/network_interface.dart';
import '../infrastructure/drafts/file_draft_store.dart';
import '../infrastructure/http/reachability_client.dart';
import '../infrastructure/http/timeout_client.dart';
import '../infrastructure/images/device_photo_source.dart';
import '../infrastructure/images/ui_photo_codec.dart';
import '../infrastructure/session/local_data.dart';
import '../infrastructure/session/secure_session_storage.dart';
import '../infrastructure/supabase/revocation_detector.dart';
import '../infrastructure/supabase/supabase_module.dart';
import '../shared/connection/connection_status_cubit.dart';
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
  http.Client httpClient(NetworkSignals signals) =>
      ReachabilityClient(TimeoutClient(http.Client()), signals);

  @lazySingleton
  NetworkSignals networkSignals() => NetworkSignals();

  @lazySingleton
  ConnectionStatusCubit connectionStatus(NetworkSignals signals) =>
      ConnectionStatusCubit(
        interface: watchNetworkInterface(),
        reached: signals.reached,
      );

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
  AuthRepository auth(
    SupabaseClient client,
    RevocationDetector revocation,
    SessionSignals signals,
  ) => AuthRepositoryImpl(AuthDatasource(client), revocation, signals);

  @lazySingleton
  SessionSignals sessionSignals() => SessionSignals();

  @lazySingleton
  OpenForms openForms() => OpenForms();

  @lazySingleton
  LocalData localData() => LocalData(temporaryDirectory: getTemporaryDirectory);

  @lazySingleton
  DraftStore drafts(LocalData localData) {
    final store = FileDraftStore(directory: getApplicationSupportDirectory);
    localData.register(store.clear);
    return store;
  }

  @lazySingleton
  CheckAccess checkAccess(AuthRepository auth) => CheckAccess(auth);

  @lazySingleton
  SessionCubit session(
    AuthRepository auth,
    CheckAccess checkAccess,
    SessionSignals signals,
    OpenForms forms,
    LocalData localData,
  ) => SessionCubit(
    repository: auth,
    checkAccess: checkAccess,
    signals: signals,
    forms: forms,
    clearLocalData: localData.clear,
  );

  @lazySingleton
  RecordChanges recordChanges() => RecordChanges();

  @lazySingleton
  MaterialTypeRepository materialTypes(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => MaterialTypeRepositoryImpl(
    MaterialTypeDatasource(client),
    changes,
    signals,
  );

  @lazySingleton
  RollRepository rolls(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => RollRepositoryImpl(RollDatasource(client), changes, signals);

  @lazySingleton
  PrinterRepository printers(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => PrinterRepositoryImpl(PrinterDatasource(client), changes, signals);

  @lazySingleton
  ChannelRepository channels(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => ChannelRepositoryImpl(ChannelDatasource(client), changes, signals);

  @lazySingleton
  SettingsRepository settings(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => SettingsRepositoryImpl(SettingsDatasource(client), changes, signals);

  @lazySingleton
  SimulationRepository simulations(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => SimulationRepositoryImpl(SimulationDatasource(client), changes, signals);

  @lazySingleton
  ProductRepository products(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => ProductRepositoryImpl(ProductDatasource(client), changes, signals);

  @lazySingleton
  PhotoRepository photos(SupabaseClient client, SessionSignals signals) =>
      PhotoRepositoryImpl(client, signals);

  @lazySingleton
  PhotoCache photoCache(PhotoRepository photos) => PhotoCache(photos);

  @lazySingleton
  SaveProduct saveProduct(PhotoRepository photos, PhotoCache cache) =>
      SaveProduct(photos, cache);

  @lazySingleton
  PhotoSource photoSource() => DevicePhotoSource();

  @lazySingleton
  PhotoCodec photoCodec() => UiPhotoCodec();

  @lazySingleton
  CategoryRepository categories(
    SupabaseClient client,
    RecordChanges changes,
    SessionSignals signals,
  ) => CategoryRepositoryImpl(client, changes, signals);

  @lazySingleton
  ConnectionRepository connection(AppEnv env, http.Client client, AppLog log) =>
      HealthConnectionRepository(
        client,
        supabaseUrl: env.supabaseUrl,
        publishableKey: env.publishableKey,
        log: log,
      );
}
