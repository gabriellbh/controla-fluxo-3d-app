import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import 'draft_codec.dart';

/// "Hoje, 14h20", ou a data.
String _savedWhen(DateTime savedAt) {
  final local = savedAt.toLocal();
  final now = DateTime.now();
  final today =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  final day = today ? 'Hoje' : formatDate(savedAt.toUtc().toIso8601String());
  String two(int value) => '$value'.padLeft(2, '0');
  return '$day, ${local.hour}h${two(local.minute)}';
}

/// `true` continua o rascunho, `false` começa do zero, `null` desiste.
Future<bool?> showResumeSheet(BuildContext context, StoredDraft draft) =>
    showCfSheet<bool>(
      context,
      title: 'Você tem um rascunho',
      builder: (context) {
        final c = context.colors;
        final name = draft.values.name.trim();
        final secondary = AppText.support.copyWith(color: c.textSecondary);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  name.isEmpty ? 'Sem nome' : name,
                  style: AppText.bodyStrong.copyWith(color: c.text),
                ),
                Text(
                  [
                    _savedWhen(draft.savedAt),
                    if (draft.summary.isNotEmpty) draft.summary,
                  ].join(' · '),
                  style: secondary,
                ),
              ],
            ),
            Text(
              'Os valores sugeridos vêm dos cadastros de agora. O que você '
              'digitou não muda.',
              style: secondary,
            ),
            CfButton(
              label: 'Continuar o rascunho',
              onPressed: () => Navigator.of(context).pop(true),
            ),
            CfButton(
              label: 'Começar do zero',
              variant: CfButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        );
      },
    );
