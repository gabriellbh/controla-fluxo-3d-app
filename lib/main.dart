import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/env.dart';
import 'app/injection.dart';
import 'app/router.dart';
import 'features/connection/presentation/invalid_config_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppEnv env;
  try {
    env = AppEnv.parse(
      environment: const String.fromEnvironment('APP_ENV'),
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
      flavor: appFlavor,
    );
  } on EnvError catch (error) {
    runApp(InvalidConfigApp(home: InvalidConfigPage(variable: error.variable)));
    return;
  }
  await configureDependencies(env);
  runApp(App(router: buildRouter()));
}
