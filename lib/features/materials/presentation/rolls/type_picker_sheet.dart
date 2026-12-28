import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/material_type.dart';
import '../../domain/material_type_repository.dart';

/// Escolha do tipo, em folha, que também cria um só com o nome (RF-M005-04).
Future<MaterialTypeOption?> showTypePickerSheet(
  BuildContext context, {
  required MaterialTypeRepository repository,
  required List<MaterialTypeOption> options,
  String? selected,
}) => showCfSheet<MaterialTypeOption>(
  context,
  title: 'Tipo de material',
  builder: (context) =>
      _Picker(repository: repository, options: options, selected: selected),
);

class _Picker extends StatefulWidget {
  const _Picker({
    required this.repository,
    required this.options,
    this.selected,
  });

  final MaterialTypeRepository repository;
  final List<MaterialTypeOption> options;
  final String? selected;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _name = TextEditingController();
  bool _creating = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    final invalid = textError(name, required: true, maxLength: 100);
    if (invalid != null) return setState(() => _error = invalid);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await widget.repository.create((
        name: name,
        defaultCostPerKg: null,
      ));
      if (mounted) Navigator.of(context).pop((id: id, name: name));
    } on AppError catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _creating
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            CfField(
              label: 'Nome do tipo',
              controller: _name,
              error: _error,
              maxLength: 100,
              textInputAction: TextInputAction.done,
              onSubmitted: _save,
            ),
            Text(
              'O tipo fica salvo mesmo se você não salvar o rolo.',
              style: AppText.support.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            CfButton(label: 'Salvar tipo', loading: _saving, onPressed: _save),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in widget.options)
              CfListRow(
                title: option.name,
                status: option.id == widget.selected
                    ? const CfStatus(CfStatusKind.ready, label: 'Escolhido')
                    : null,
                onTap: () => Navigator.of(context).pop(option),
              ),
            const SizedBox(height: AppSpacing.md),
            CfButton(
              label: 'Criar tipo',
              icon: AppIcons.add,
              variant: CfButtonVariant.secondary,
              onPressed: () => setState(() => _creating = true),
            ),
          ],
        );
}
