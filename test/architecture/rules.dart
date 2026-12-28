/// Regras da constituição conferidas por texto, sobre `caminho → conteúdo`.
library;

/// Onde `double` é medida ou posição na tela (RN-M001-02).
const _visual = [
  'lib/app/theme/',
  'lib/app/gallery/',
  'lib/shared/components/',
];

bool isGenerated(String path) =>
    RegExp(r'\.(g|freezed|config)\.dart$').hasMatch(path);

final _comments = RegExp(r'//[^\n]*|/\*.*?\*/', dotAll: true);
final _strings = RegExp(
  r"'(?:\\.|[^'\\\n])*'"
  '|'
  r'"(?:\\.|[^"\\\n])*"',
);
final _interpolation = RegExp(r'\$\{([^}]*)\}');

/// Tira comentários e textos; o código dentro de `${…}` continua valendo.
String _code(String source) => source
    .replaceAllMapped(
      _strings,
      (match) =>
          _interpolation.allMatches(match[0]!).map((i) => i[1]).join(' '),
    )
    .replaceAll(_comments, '');

Iterable<String> doubleViolations(Map<String, String> sources) => [
  for (final MapEntry(key: path, value: source) in sources.entries)
    if (!_visual.any(path.startsWith) &&
        RegExp(r'\b(double|num|toDouble)\b').hasMatch(_code(source)))
      path,
];

final _directive = RegExp(
  r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""",
  multiLine: true,
);

Iterable<String> importViolations(Map<String, String> sources) {
  final violations = <String>[];
  for (final MapEntry(key: path, value: source) in sources.entries) {
    final feature = RegExp(r'^lib/features/([^/]+)/').firstMatch(path)?[1];
    final inDomain = RegExp(r'^lib/features/[^/]+/domain/').hasMatch(path);
    final mayUseSupabase =
        path.startsWith('lib/infrastructure/') ||
        RegExp(r'^lib/features/[^/]+/data/').hasMatch(path) ||
        path.startsWith('lib/app/');

    for (final match in _directive.allMatches(source)) {
      final target = match[1]!;
      // Importação relativa vira caminho dentro do projeto.
      final resolved = target.contains(':')
          ? target
          : Uri.parse(path).resolve(target).path;
      final forbidden =
          (inDomain &&
              RegExp(
                r'^(package:flutter|dart:(convert|ui|io)|package:(supabase|json_annotation|http))|/(data|presentation)/|^lib/(app|infrastructure)/',
              ).hasMatch(resolved)) ||
          (!mayUseSupabase &&
              RegExp(r'^package:(supabase|postgrest|gotrue)')
                  .hasMatch(target)) ||
          (feature == 'materials' && resolved.contains('features/printers/')) ||
          (target.startsWith('package:decimal/') &&
              path != 'lib/core/decimal_math.dart');
      if (forbidden) violations.add('$path: $target');
    }

    if (!path.startsWith('lib/app/') &&
        RegExp(r'\bgetIt\b').hasMatch(_code(source))) {
      violations.add('$path: getIt fora de app/');
    }
  }
  return violations;
}

/// Telas da 001 e da 002 que ainda têm medidas escritas à mão. A lista só
/// encolhe: a T005 e a T010 da spec 003 a esvaziam.
const pendingStyle = [
  'lib/app/more/more_page.dart',
  'lib/features/auth/presentation/auth_widgets.dart',
  'lib/features/auth/presentation/login/login_page.dart',
  'lib/features/auth/presentation/password/change_password_page.dart',
  'lib/features/auth/presentation/session_expired/session_expired_sheet.dart',
  'lib/features/auth/presentation/splash_page.dart',
  'lib/features/connection/presentation/connection_page.dart',
  'lib/features/connection/presentation/status_layout.dart',
];

final _literalColor = RegExp(
  r'\bColor(\.from\w+)?\(|\b(Cupertino)?Colors\.(?!transparent\b)',
);

final _literalSize = RegExp(
  r'\b(fontSize|size|width|height|dimension|spacing|runSpacing|radius|'
  r'(min|max)(Width|Height))\s*:\s*(?!0\b)\d'
  r'|\bEdgeInsets(Directional)?\.\w+\([^)]*(?<![\w.])(?!0\b)\d'
  r'|\bRadius\.circular\(\s*(?!0\b)\d',
);

/// Cor só existe no tema. Tamanho, no tema e no código do design: as telas usam
/// os tokens (RF-M003-07).
Iterable<String> styleViolations(Map<String, String> sources) => [
  for (final MapEntry(key: path, value: source) in sources.entries)
    if (!path.startsWith('lib/app/theme/') &&
        (_literalColor.hasMatch(_code(source)) ||
            (!_visual.any(path.startsWith) &&
                _literalSize.hasMatch(_code(source)))))
      path,
];
