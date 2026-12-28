import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../components/components.dart';

/// Registro excluído, ou endereço que não é de registro nenhum.
class MissingRecordScreen extends StatelessWidget {
  const MissingRecordScreen({
    required this.title,
    required this.backLabel,
    required this.onBack,
    super.key,
  });

  /// Como "Este material não existe mais".
  final String title;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SingleChildScrollView(
      child: CfEmptyState(
        icon: AppIcons.missing,
        title: title,
        message: 'Pode ter sido excluído por outra pessoa.',
        actions: [CfButton(label: backLabel, onPressed: onBack)],
      ),
    ),
  );
}
