import 'dart:async';

import 'package:flutter/widgets.dart';

import '../features/auth/presentation/session_cubit.dart';
import '../features/products/domain/photo.dart';
import 'app.dart';
import 'areas.dart';
import 'default_printer_pending.dart';
import 'env.dart';
import 'injection.dart';
import 'photo_cleanup.dart';
import 'router.dart';

/// Monta as dependências e devolve o aplicativo, já conferindo a sessão.
Future<Widget> buildApp(AppEnv env) async {
  await configureDependencies(env);
  final session = getIt<SessionCubit>();
  clearPhotosOnAccountChange(session, getIt());
  unawaited(session.start());
  unawaited(getIt<PhotoSource>().discardLost());
  return App(
    session: session,
    auth: getIt(),
    connectionStatus: getIt(),
    router: buildRouter(
      session: session,
      auth: getIt(),
      forms: getIt(),
      connection: getIt(),
      isProduction: env.isProduction,
      serverUrl: env.supabaseUrl,
      areas: appAreas(
        getIt(),
        printers: (
          printers: getIt(),
          types: getIt(),
          settings: getIt(),
          changes: getIt(),
          forms: getIt(),
        ),
        materials: (
          types: getIt(),
          rolls: getIt(),
          changes: getIt(),
          forms: getIt(),
        ),
        simulations: (
          simulations: getIt(),
          printers: getIt(),
          types: getIt(),
          rolls: getIt(),
          channels: getIt(),
          settings: getIt(),
          changes: getIt(),
          forms: getIt(),
          drafts: getIt(),
          account: () => session.state.account?.id,
        ),
        products: (
          products: getIt(),
          categories: getIt(),
          photos: getIt(),
          saveProduct: getIt(),
          photoSource: getIt(),
          photoCodec: getIt(),
          printers: getIt(),
          types: getIt(),
          rolls: getIt(),
          channels: getIt(),
          settings: getIt(),
          simulations: getIt(),
          changes: getIt(),
          forms: getIt(),
        ),
        settings: (
          settings: getIt(),
          channels: getIt(),
          changes: getIt(),
          forms: getIt(),
          defaultPrinter: defaultPrinterPending(getIt()),
        ),
      ),
      drafts: getIt(),
    ),
  );
}
