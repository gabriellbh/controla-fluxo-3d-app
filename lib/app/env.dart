/// Configuração de um ambiente. Dart puro: é usada também por
/// `tool/check_env.dart`, antes do build.
final class AppEnv {
  const AppEnv._(this.name, this.supabaseUrl, this.publishableKey);

  /// Recusa valor ausente ou incoerente, dizendo qual corrigir. A mensagem
  /// nunca mostra o conteúdo.
  factory AppEnv.parse({
    required String environment,
    required String supabaseUrl,
    required String publishableKey,
    String? flavor,
  }) {
    final name = environment.trim();
    final url = supabaseUrl.trim();
    final key = publishableKey.trim();

    if (name != 'dev' && name != 'prod') {
      throw const EnvError('APP_ENV', 'use "dev" ou "prod"');
    }
    if (flavor != null && flavor != name) {
      throw const EnvError('APP_ENV', 'é diferente do flavor do aplicativo');
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const EnvError('SUPABASE_URL', 'informe o endereço completo');
    }
    if (name == 'prod' && uri.scheme != 'https') {
      throw const EnvError('SUPABASE_URL', 'a produção exige https');
    }

    if (!key.startsWith('sb_publishable_')) {
      throw const EnvError(
        'SUPABASE_PUBLISHABLE_KEY',
        'use a chave pública, que começa com "sb_publishable_"',
      );
    }

    return AppEnv._(name, url, key);
  }

  final String name;
  final String supabaseUrl;
  final String publishableKey;

  bool get isProduction => name == 'prod';
}

final class EnvError implements Exception {
  const EnvError(this.variable, this.hint);

  final String variable;
  final String hint;

  @override
  String toString() => '$variable: $hint';
}
