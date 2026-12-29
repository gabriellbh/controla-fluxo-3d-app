import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/components/components.dart';

/// A simulação foi salva com regras de cálculo mais novas que as deste
/// aplicativo (RN-M009-01).
class UpdateRequired extends StatelessWidget {
  const UpdateRequired({
    required this.name,
    required this.purpose,
    required this.onView,
    this.message =
        'Esta simulação foi salva com regras de cálculo mais novas. Você '
        'ainda pode consultá-la.',
    this.viewLabel = 'Ver a simulação',
    super.key,
  });

  final String name;

  /// Como "editar".
  final String purpose;
  final VoidCallback onView;
  final String message;
  final String viewLabel;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(name)),
    body: SingleChildScrollView(
      child: CfEmptyState(
        icon: AppIcons.device,
        title: 'Atualize o aplicativo para $purpose',
        message: message,
        actions: [
          CfButton(label: viewLabel, onPressed: onView),
          Text(
            'A atualização chega pelo TestFlight ou pelo teste interno do '
            'Google Play.',
            textAlign: TextAlign.center,
            style: AppText.support.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
