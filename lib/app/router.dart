import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/connection/presentation/connection_cubit.dart';
import '../features/connection/presentation/connection_page.dart';
import 'env.dart';
import 'injection.dart';

GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) {
        final env = getIt<AppEnv>();
        return BlocProvider(
          create: (_) => ConnectionCubit(getIt())..check(),
          child: ConnectionPage(
            isProduction: env.isProduction,
            serverUrl: env.supabaseUrl,
          ),
        );
      },
    ),
  ],
);
