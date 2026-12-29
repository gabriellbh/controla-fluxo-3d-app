import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../domain/simulation.dart';
import '../list/comparison_selection.dart';
import '../simulations_area.dart';
import 'comparison_table.dart';

/// `ids` do endereço: repetidos e inválidos são ignorados.
List<String> comparedIds(String? text) => {
  for (final id in (text ?? '').split(','))
    if (isRecordId(id)) id,
}.toList();

bool _inRange(int count) => count >= minCompared && count <= maxCompared;

/// Simulações lado a lado, com os valores salvos (RF-M009-08).
class CompareSimulationsPage extends StatelessWidget {
  const CompareSimulationsPage({
    required this.deps,
    required this.ids,
    super.key,
  });

  final SimulationsDeps deps;
  final List<String> ids;

  @override
  Widget build(BuildContext context) => FormLoader<List<Simulation>>(
    load: () async =>
        _inRange(ids.length) ? await deps.simulations.findMany(ids) : const [],
    errorTitle: 'Não foi possível carregar a comparação',
    missingTitle: 'Esta simulação não existe mais',
    backLabel: 'Ver simulações',
    onBack: () => context.go(SimulationRoutes.list),
    builder: (context, items) => _Comparison(
      items: items,
      missing: _inRange(ids.length) ? ids.length - items.length : 0,
    ),
  );
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.items, required this.missing});

  final List<Simulation> items;
  final int missing;

  @override
  Widget build(BuildContext context) {
    final gone = missing == 0
        ? null
        : missing == 1
        ? '1 simulação não existe mais.'
        : '$missing simulações não existem mais.';
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(SimulationRoutes.list),
        ),
        title: const AppMaxTextScale(
          max: AppTextScale.header,
          child: Text('Comparar simulações'),
        ),
      ),
      body: items.length < minCompared
          ? SingleChildScrollView(
              child: CfEmptyState(
                icon: AppIcons.compare,
                title: 'Escolha de 2 a 4 simulações para comparar.',
                message: gone ?? 'Volte à lista e marque as que quer ver.',
                actions: [
                  CfButton(
                    label: 'Ver simulações',
                    onPressed: () => context.go(SimulationRoutes.list),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (gone != null)
                  CfNote(
                    kind: CfNoteKind.warning,
                    fullWidth: true,
                    message: gone,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: Text(
                    'A primeira é a referência. As outras mostram a diferença '
                    'para ela.',
                    style: AppText.support.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),
                Expanded(child: ComparisonTable(items: items)),
              ],
            ),
    );
  }
}
