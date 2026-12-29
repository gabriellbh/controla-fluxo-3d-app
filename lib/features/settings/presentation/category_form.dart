import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/forms/form_loader.dart';
import '../../../shared/forms/record_form_cubit.dart';
import '../../../shared/forms/record_form_scaffold.dart';
import '../domain/settings.dart';
import 'settings_area.dart';

/// Lê a linha de parâmetros e só então abre o formulário da categoria.
class CategoryLoader extends StatelessWidget {
  const CategoryLoader({required this.deps, required this.builder, super.key});

  final SettingsDeps deps;
  final Widget Function(BuildContext context, Settings settings) builder;

  @override
  Widget build(BuildContext context) => FormLoader<Settings>(
    load: deps.settings.get,
    builder: builder,
    errorTitle: 'Não foi possível carregar o formulário',
    missingTitle: 'As configurações não estão disponíveis',
    backLabel: 'Ver as configurações',
    onBack: () => context.go(SettingsRoutes.home),
  );
}

/// Formulário de uma categoria: salvar volta à tela que o abriu, e
/// "Recarregar" relê a linha inteira, inclusive o conflito vindo de outra
/// categoria.
class CategoryFormScaffold<V> extends StatelessWidget {
  const CategoryFormScaffold({
    required this.deps,
    required this.cubit,
    required this.title,
    required this.saved,
    required this.failed,
    required this.unknown,
    required this.fields,
    required this.focusNodes,
    this.onReload,
    super.key,
  });

  final SettingsDeps deps;
  final RecordFormCubit<V> cubit;
  final String title;
  final String saved;
  final String failed;
  final String unknown;
  final List<Widget> Function(BuildContext context, RecordFormState<V> state)
  fields;
  final Map<String, FocusNode> focusNodes;
  final ValueChanged<V>? onReload;

  @override
  Widget build(BuildContext context) => RecordFormScaffold<V>(
    cubit: cubit,
    forms: deps.forms,
    focusNodes: focusNodes,
    onReload: onReload,
    texts: (
      title: title,
      submit: 'Salvar',
      saved: saved,
      failed: failed,
      unknown: unknown,
    ),
    onSaved: (context, id) => context.pop(),
    onDeleted: (context) => context.go(SettingsRoutes.home),
    onViewList: (context) => context.go(SettingsRoutes.home),
    fields: fields,
  );
}
