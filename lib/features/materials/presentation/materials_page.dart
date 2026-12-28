import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_dimens.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/components/components.dart';
import 'materials_area.dart';
import 'types/material_type_list.dart';

enum MaterialsView { rolls, types }

/// As duas visões (RF-M005-01). Alternar não empilha, e cada uma guarda o
/// próprio estado.
class MaterialsPage extends StatefulWidget {
  const MaterialsPage({required this.deps, super.key});

  final MaterialsDeps deps;

  @override
  State<MaterialsPage> createState() => _MaterialsPageState();
}

class _MaterialsPageState extends State<MaterialsPage> {
  var _view = MaterialsView.rolls;
  String? _address;

  /// Cada visão com a própria rolagem: a ativa usa a da aba.
  final _idle = [ScrollController(), ScrollController()];
  final _built = <MaterialsView>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uri = GoRouter.of(context).routeInformationProvider.value.uri;
    if (uri.path != MaterialRoutes.rolls || '$uri' == _address) return;
    _address = '$uri';
    _view = uri.queryParameters['view'] == 'types'
        ? MaterialsView.types
        : MaterialsView.rolls;
  }

  @override
  void dispose() {
    for (final controller in _idle) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabScroll = PrimaryScrollController.maybeOf(context);
    _built.add(_view);
    final types = _view == MaterialsView.types;
    return Scaffold(
      appBar: AppBar(
        title: const AppMaxTextScale(
          max: AppTextScale.header,
          child: Text('Materiais'),
        ),
        actions: [
          if (types)
            IconButton(
              onPressed: () => context.push(MaterialRoutes.newType),
              tooltip: 'Novo tipo',
              icon: const Icon(AppIcons.add),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: CfSegmented(
              options: const {
                MaterialsView.rolls: 'Rolos',
                MaterialsView.types: 'Tipos',
              },
              value: _view,
              onChanged: (view) => setState(() => _view = view),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _view.index,
              children: [
                for (final view in MaterialsView.values)
                  PrimaryScrollController(
                    controller: view == _view && tabScroll != null
                        ? tabScroll
                        : _idle[view.index],
                    // A lista só carrega quando é aberta pela primeira vez.
                    child: _built.contains(view)
                        ? _content(view)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(MaterialsView view) => switch (view) {
    MaterialsView.rolls => const SizedBox.shrink(),
    MaterialsView.types => MaterialTypeList(deps: widget.deps),
  };
}
