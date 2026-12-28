import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/decimal.dart';
import '../../shared/components/components.dart';
import '../../shared/fields/field_rules.dart';
import '../../shared/format/formats.dart';
import '../../shared/format/spoken.dart';
import '../../shared/forms/record_detail_cubit.dart';
import '../../shared/forms/record_detail_scaffold.dart';
import '../../shared/forms/record_form_cubit.dart';
import '../theme/app_dimens.dart';
import 'sample_repository.dart';

typedef _Record = (SampleValues, RecordTarget);

/// Detalhe do registro falso, com o que provocar no próximo envio.
class SamplePage extends StatefulWidget {
  const SamplePage({required this.repository, required this.path, super.key});

  final SampleRepository repository;
  final String path;

  @override
  State<SamplePage> createState() => _SamplePageState();
}

class _SamplePageState extends State<SamplePage> {
  late final _cubit = RecordDetailCubit<_Record>(
    read: widget.repository.read,
    id: sampleId,
    changes: widget.repository.changes,
    entity: sampleEntity,
  )..refresh();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Widget _value(String label, String formatted) => CfKeyValue(
    label: label,
    value: formatted,
    valueSemantics: spokenText(formatted),
  );

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<_Record>(
    cubit: _cubit,
    title: 'Amostra',
    errorTitle: 'Não foi possível carregar o registro',
    missingTitle: 'Este registro não existe mais',
    backLabel: 'Criar outro',
    onBack: () => context.push('${widget.path}/new'),
    builder: (context, record) {
      final (values, _) = record;
      final repository = widget.repository;
      Decimal? number(ParseResult result) =>
          result is ParsedDecimal ? result.value : null;
      final minutes = readDuration(values.hours, values.minutes).minutes;
      return [
        CfKeyValue(label: 'Nome', value: values.name),
        _value('Preço', formatMoney(number(values.price))),
        _value('Peso', formatWeight(number(values.weight))),
        _value('Compra', formatDate(values.purchased)),
        _value('Tempo', formatDuration(minutes)),
        const SizedBox(height: AppSpacing.lg),
        CfButton(
          label: 'Editar',
          onPressed: () => context.push('${widget.path}/edit', extra: record),
        ),
        const SizedBox(height: AppSpacing.sm),
        CfButton(
          label: 'Novo',
          variant: CfButtonVariant.secondary,
          onPressed: () => context.push('${widget.path}/new'),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Text('No próximo envio:'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final fault in SampleFault.values)
              CfChip(
                label: fault.label,
                selected: repository.fault == fault,
                onTap: () => setState(() => repository.fault = fault),
              ),
            CfChip(
              label: 'Demora de 3 s',
              selected: repository.delay > Duration.zero,
              onTap: () => setState(
                () => repository.delay = repository.delay > Duration.zero
                    ? Duration.zero
                    : const Duration(seconds: 3),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        CfButton(
          label: 'Alterar pelo "web"',
          variant: CfButtonVariant.text,
          onPressed: repository.changeElsewhere,
        ),
        CfButton(
          label: 'Excluir pelo "web"',
          variant: CfButtonVariant.text,
          onPressed: repository.deleteElsewhere,
        ),
      ];
    },
  );
}
