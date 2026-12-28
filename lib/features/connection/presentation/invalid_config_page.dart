import 'package:flutter/material.dart';

import '../../../app/theme/app_icons.dart';
import 'status_layout.dart';

/// Pacote gerado com configuração errada: mostra o nome do valor, nunca o
/// conteúdo, e não conecta (RF-M001-06).
class InvalidConfigPage extends StatelessWidget {
  const InvalidConfigPage({required this.variable, super.key});

  final String variable;

  @override
  Widget build(BuildContext context) => StatusLayout(
    icon: AppIcons.error,
    title: 'Este aplicativo foi gerado com a configuração errada.',
    lines: [variable],
  );
}
