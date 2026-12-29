import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/field_pair.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../domain/channel.dart';
import '../../domain/channel_rules.dart';
import '../channel_routes.dart';
import '../channel_texts.dart';
import 'channel_form_values.dart';

const _basisHelp = {
  FixedFeeBasis.perUnit: '3 peças pagam 3 taxas.',
  FixedFeeBasis.perOrder: '3 peças no mesmo pedido pagam 1 taxa.',
};

/// Novo canal, sem [id], ou edição, já no campo [focus].
class ChannelFormPage extends StatelessWidget {
  const ChannelFormPage({required this.deps, this.id, this.focus, super.key});

  final ChannelsDeps deps;
  final String? id;
  final String? focus;

  @override
  Widget build(BuildContext context) => FormLoader<({Channel? channel})>(
    load: () async =>
        (channel: id == null ? null : await deps.channels.find(id!)),
    errorTitle: 'Não foi possível carregar o formulário',
    missingTitle: 'Este canal não existe mais',
    backLabel: 'Ver os canais',
    onBack: () => context.go(ChannelRoutes.list),
    builder: (context, data) => _Form(
      deps: deps,
      original: data.channel,
      focus: focus == 'commission' ? focus : null,
    ),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, this.original, this.focus});

  final ChannelsDeps deps;
  final Channel? original;
  final String? focus;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Channel? _original = widget.original;
  late final _cubit = RecordFormCubit<ChannelValues>(
    initial: _original == null
        ? emptyChannelValues
        : channelValuesOf(_original),
    target: _original?.info.target,
    save: _save,
    validate: _validate,
    reload: _reload,
    fieldErrors: (code) =>
        code == AppErrorCode.duplicate ? {'name': code.message} : null,
  );

  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _commission = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _tax = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _margin = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _fee = DecimalFieldController(decimals: 2);
  final _packaging = DecimalFieldController(decimals: 2);
  final _focus = {
    for (final field in [
      'name',
      'commission',
      'tax',
      'margin',
      'fee',
      'basis',
      'packaging',
      'notes',
    ])
      field: FocusNode(),
  };
  FixedFeeBasis? _basis;

  /// Os erros que cruzam campos passam a acompanhar depois de recusados.
  bool _watch = false;

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
    final field = widget.focus;
    if (field != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus[field]?.requestFocus(),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _notes,
      _commission,
      _tax,
      _margin,
      _fee,
      _packaging,
    ]) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  Map<String, String> _validate(ChannelValues values) {
    _watch = true;
    return validateChannel(values);
  }

  Future<String> _save(ChannelValues values, RecordTarget? target) {
    final input = channelInputOf(values);
    return target == null
        ? widget.deps.channels.create(input)
        : widget.deps.channels.update(target, input);
  }

  Future<(ChannelValues, RecordTarget)> _reload() async {
    final channel = await widget.deps.channels.find(_original!.info.id);
    return (channelValuesOf(channel), channel.info.target);
  }

  void _fill(ChannelValues values) {
    _name.text = values.name;
    _notes.text = values.notes;
    _commission.decimal = decimalOf(values.commission);
    _tax.decimal = decimalOf(values.tax);
    _margin.decimal = decimalOf(values.margin);
    _fee.decimal = decimalOf(values.fee);
    _packaging.decimal = decimalOf(values.packaging);
    _basis = values.basis;
  }

  void _change(String field) {
    final ChannelValues values = (
      name: _name.text.trim(),
      commission: _commission.parsed,
      tax: _tax.parsed,
      margin: _margin.parsed,
      fee: _fee.parsed,
      basis: _basis,
      packaging: _packaging.parsed,
      notes: _notes.text.trim(),
    );
    _cubit.change(values, field: field);
    if (!_watch) return;
    if (const ['commission', 'tax', 'margin'].contains(field)) {
      final sum = percentSumError(values);
      final current = _cubit.state.errors['margin'];
      if (sum != null || current == percentSumMessage) {
        _cubit.setError('margin', sum);
      }
    }
    if (field == 'fee' || field == 'basis') {
      _cubit.setError('basis', basisError(values));
    }
  }

  Widget _percent(
    String field,
    String label,
    DecimalFieldController controller,
    RecordFormState<ChannelValues> state,
  ) => DecimalField.percent(
    label: label,
    controller: controller,
    focusNode: _focus[field],
    error: state.errors[field],
    onChanged: (_) => _change(field),
  );

  Widget _money(
    String field,
    String label,
    DecimalFieldController controller,
    RecordFormState<ChannelValues> state,
  ) => DecimalField.money(
    label: label,
    controller: controller,
    focusNode: _focus[field],
    error: state.errors[field],
    onChanged: (_) => _change(field),
  );

  /// Três colunas; uma com a fonte ampliada. No iOS o campo leva o botão de
  /// avançar do teclado, que não cabe em um terço da tela: ficam duas.
  Widget _percents(RecordFormState<ChannelValues> state) {
    final commission = _percent('commission', 'Comissão', _commission, state);
    final tax = _percent('tax', 'Imposto', _tax, state);
    final margin = _percent('margin', 'Margem', _margin, state);
    if (isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [commission, tax, margin],
      );
    }
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [FieldPair(commission, tax), margin],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Expanded(child: commission),
        Expanded(child: tax),
        Expanded(child: margin),
      ],
    );
  }

  Widget _sum(ChannelValues values) {
    final parsed = [values.commission, values.tax, values.margin];
    final sum = parsed.any((item) => item is ParseError)
        ? null
        : percentSum(parsed.map(decimalOf));
    return CfPercentBar(
      label: 'Soma dos três',
      value: formatPercent(sum),
      valueSemantics: sum == null ? 'não informado' : null,
      percent: sum,
      help: 'Precisa ficar abaixo de 100%.',
    );
  }

  Widget _bases(RecordFormState<ChannelValues> state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      Text('Como a taxa fixa é cobrada', style: AppText.label),
      for (final basis in FixedFeeBasis.values)
        CfOptionCard(
          title: fixedFeeBasisLabels[basis]!,
          description: _basisHelp[basis]!,
          selected: _basis == basis,
          focusNode: basis == FixedFeeBasis.perUnit ? _focus['basis'] : null,
          onTap: () {
            setState(() => _basis = basis);
            _change('basis');
          },
        ),
      if (state.errors['basis'] case final error?) CfFieldError(error),
    ],
  );

  @override
  Widget build(BuildContext context) => RecordFormScaffold<ChannelValues>(
    cubit: _cubit,
    forms: widget.deps.forms,
    focusNodes: _focus,
    onReload: (values) => setState(() => _fill(values)),
    texts: (
      title: _original?.name ?? 'Novo canal',
      submit: 'Salvar canal',
      saved: 'Canal salvo.',
      failed: 'O canal não foi salvo.',
      unknown: 'Não sabemos se o canal foi salvo',
    ),
    onSaved: (context, id) => _original == null
        ? context.pushReplacement(ChannelRoutes.channel(id))
        : context.pop(),
    onDeleted: (context) => context.go(ChannelRoutes.list),
    onViewList: (context) => context.go(ChannelRoutes.list),
    fields: (context, state) => [
      if (_original != null && !_original.isConfigured)
        const CfNote(
          kind: CfNoteKind.info,
          message:
              'Este canal ainda não foi configurado. Digite 0 no que não se '
              'aplica.',
        ),
      CfField(
        label: 'Nome do canal',
        controller: _name,
        focusNode: _focus['name'],
        error: state.errors['name'],
        maxLength: 100,
        onChanged: (_) => _change('name'),
      ),
      _percents(state),
      _sum(state.values),
      _money('fee', 'Taxa fixa', _fee, state),
      _bases(state),
      _money('packaging', 'Embalagem por peça', _packaging, state),
      const CfNote(
        kind: CfNoteKind.info,
        message:
            'Confira as taxas na fonte oficial do canal. Elas podem mudar.',
      ),
      CfField(
        label: 'Observações (opcional)',
        controller: _notes,
        focusNode: _focus['notes'],
        error: state.errors['notes'],
        maxLength: 2000,
        maxLines: 4,
        onChanged: (_) => _change('notes'),
      ),
    ],
  );
}
