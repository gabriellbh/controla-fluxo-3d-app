import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/category.dart';
import '../../domain/category_repository.dart';

/// Cria, ou renomeia [category], salvando na hora. Devolve o `id` salvo; nulo
/// se nada foi gravado.
Future<String?> showCategoryDialog(
  BuildContext context, {
  required CategoryRepository categories,
  Category? category,
}) => showCfDialog<String>(
  context,
  title: category == null ? 'Nova categoria' : 'Renomear categoria',
  content: _CategoryForm(categories: categories, category: category),
  actions: (_) => const [],
);

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({required this.categories, required this.category});

  final CategoryRepository categories;
  final Category? category;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  String? _error;
  String? _failure;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    final error = textError(name, required: true, maxLength: 60);
    if (error != null) return setState(() => _error = error);
    setState(() {
      _saving = true;
      _error = null;
      _failure = null;
    });
    try {
      final category = widget.category;
      final String id;
      if (category == null) {
        id = await widget.categories.create(name);
      } else {
        await widget.categories.rename((
          id: category.id,
          version: category.version,
        ), name);
        id = category.id;
      }
      if (mounted) Navigator.of(context).pop(id);
    } on AppError catch (cause) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (cause.code == AppErrorCode.duplicate) {
          _error = 'Já existe uma categoria com este nome.';
        } else {
          _failure = cause.message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      if (_failure case final failure?)
        CfNote(kind: CfNoteKind.error, message: failure),
      CfField(
        label: 'Nome',
        controller: _name,
        error: _error,
        textInputAction: TextInputAction.done,
        onSubmitted: _save,
      ),
      CfButton(
        label: widget.category == null ? 'Criar categoria' : 'Salvar',
        loading: _saving,
        onPressed: _save,
      ),
      CfButton(
        label: 'Cancelar',
        variant: CfButtonVariant.secondary,
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
      ),
    ],
  );
}
