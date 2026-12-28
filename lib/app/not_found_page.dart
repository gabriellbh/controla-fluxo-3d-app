import 'package:flutter/material.dart';

import '../shared/components/components.dart';
import 'theme/app_icons.dart';

/// Endereço desconhecido (RF-M003-05).
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: CfEmptyState(
          icon: AppIcons.missing,
          title: 'Página não encontrada',
          message: 'O endereço aberto não existe no aplicativo.',
          actions: [CfButton(label: 'Voltar ao início', onPressed: onBack)],
        ),
      ),
    ),
  );
}
