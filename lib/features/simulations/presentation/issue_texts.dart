/// Cada pendência do cálculo vira texto, campo e, quando há o que cadastrar,
/// atalho. Mesmos textos do web.
library;

import '../../channels/presentation/channel_routes.dart';
import '../../materials/presentation/materials_area.dart';
import '../../pricing/domain/pricing.dart';
import '../../printers/presentation/printers_area.dart';
import '../../settings/presentation/settings_area.dart';
import '../domain/simulation.dart';
import 'form/simulation_form_cubit.dart';

typedef IssueShortcut = ({String label, String path});

/// [field] é o que recebe o foco, `null` quando só o cadastro resolve.
/// [message] vai sob o campo; [always], mesmo antes de a pessoa pedir a lista.
typedef FormIssue = ({
  String? field,
  String text,
  String message,
  IssueShortcut? shortcut,
  bool always,
});

const _zeroOrValue = 'Preencha este campo ou digite 0.';

/// Nome do campo na tela, rótulo e texto de ausente.
const _fields = <PricingField, (String, String, String?)>{
  BatchField.pieces: ('pieces', 'Peças no lote', 'Informe as peças no lote.'),
  BatchField.printMinutes: (
    'printTime',
    'Tempo de impressão',
    'Informe o tempo de impressão.',
  ),
  BatchField.averagePower: (
    'averagePower',
    'Potência média',
    'Informe a potência média.',
  ),
  BatchField.preparationMinutes: ('preparation', 'Preparação', null),
  BatchField.finishingMinutes: ('finishing', 'Acabamento', null),
  BatchField.assemblyMinutes: ('assembly', 'Montagem', null),
  BatchField.failureRate: ('failureRate', 'Reserva para falhas', null),
  BatchField.packagingPerPiece: ('packaging', 'Embalagem por peça', null),
  BatchField.extraCosts: ('extraCosts', 'Outros custos', null),
  TermsField.commission: ('commission', 'Comissão', null),
  TermsField.tax: ('tax', 'Imposto', null),
  TermsField.fixedFee: ('fixedFee', 'Taxa fixa', null),
  TermsField.fixedFeeBasis: (
    'fixedFeeBasis',
    'Forma da taxa fixa',
    'Escolha como a taxa fixa é cobrada.',
  ),
  TermsField.unitsPerOrder: (
    'unitsPerOrder',
    'Unidades por pedido',
    'Informe as unidades por pedido.',
  ),
  TermsField.margin: ('margin', 'Margem', null),
  TermsField.markup: ('markup', 'Markup', 'Informe o markup.'),
};

/// O que o canal preenche quando está configurado.
const _fromChannel = {
  'packaging': 'Informe a embalagem por peça.',
  'commission': 'Informe a comissão.',
  'tax': 'Informe o imposto.',
  'fixedFee': 'Informe a taxa fixa.',
  'margin': 'Informe a margem.',
};

FormIssue _sentence(
  String? field,
  String text, {
  IssueShortcut? shortcut,
  bool always = false,
}) => (
  field: field,
  text: text,
  message: text,
  shortcut: shortcut,
  always: always,
);

FormIssue _source(SourceIssue issue, SimulationFormState state) {
  final gone = issue.unavailable;
  switch (issue.field) {
    case PrinterSource():
      if (state.sources.printers.isEmpty) {
        return _sentence(
          'printerId',
          'Cadastre uma impressora para simular.',
          always: true,
          shortcut: (label: 'Cadastrar impressora', path: PrinterRoutes.create),
        );
      }
      return _sentence(
        'printerId',
        gone
            ? 'A impressora escolhida não está mais disponível.'
            : 'Escolha uma impressora.',
        always: true,
      );
    case ChannelSource():
      return _sentence(
        'channelId',
        gone
            ? 'O canal escolhido não está mais disponível.'
            : 'Escolha um canal.',
        always: true,
      );
    case MaterialTypeSource(:final index):
      return _sentence(
        'materials.$index.type',
        gone
            ? 'O tipo escolhido não está mais disponível.'
            : 'Escolha o tipo do material ${index + 1}.',
        always: true,
      );
    case MaterialRollSource(:final index):
      return _sentence(
        'materials.$index.roll',
        'O rolo escolhido não está mais disponível.',
        always: true,
      );
  }
}

FormIssue _calculation(CalculationIssue issue, SimulationFormState state) {
  final CalculationIssue(:field, :reason) = issue;
  final calculation = state.calculation;
  final values = state.values;

  switch (field) {
    case MaterialCostPerKg(:final index):
      final type = calculation.materials[index].type!;
      return _sentence(
        'materials.$index.type',
        '${type.name} está sem custo padrão. Escolha um rolo ou informe o '
            'custo.',
        always: true,
        shortcut: (
          label: 'Editar tipo',
          path: '${MaterialRoutes.rolls}/types/${type.id}/edit',
        ),
      );
    case MaterialWeight(:final index):
      final name = 'materials.$index.weight';
      final invalid = state.fieldErrors[name];
      return (
        field: name,
        text: invalid == null
            ? 'Informe o peso do material ${index + 1}.'
            : 'Peso do material ${index + 1}: $invalid',
        message: invalid ?? _zeroOrValue,
        shortcut: null,
        always: false,
      );
    case BatchField.materials:
      return _sentence(
        'materials.0.weight',
        'Informe o peso de ao menos um material.',
      );
    case TermsField.tax || TermsField.margin
        when reason == IssueReason.limitReached:
      final sum = field == TermsField.tax
          ? 'comissão e imposto'
          : 'comissão, imposto e margem';
      return _sentence(
        field == TermsField.tax ? 'tax' : 'margin',
        'A soma de $sum deve ser menor que 100%.',
        always: true,
      );
    case BatchField.printerPrice || BatchField.printerLifespanHours:
      final price = field == BatchField.printerPrice;
      return _sentence(
        null,
        'A impressora está sem ${price ? 'valor de aquisição' : 'vida útil'}.',
        shortcut: (
          label: 'Abrir impressora',
          path: PrinterRoutes.edit(
            calculation.printer!.id,
            price ? 'purchasePrice' : 'lifespanHours',
          ),
        ),
      );
    case BatchField.energyTariff:
      return _sentence(
        null,
        'O valor do kWh não está configurado.',
        shortcut: (
          label: 'Abrir Energia',
          path: SettingsRoutes.energy('tariff'),
        ),
      );
    case BatchField.maintenanceCostPerHour:
      return _sentence(
        null,
        'Nenhuma manutenção está configurada.',
        shortcut: (
          label: 'Abrir Manutenção',
          path: SettingsRoutes.maintenance('costPerHour'),
        ),
      );
    case BatchField.laborCostPerHour:
      return _sentence(
        null,
        'O valor da hora de trabalho não está configurado.',
        shortcut: (label: 'Abrir Mão de obra', path: SettingsRoutes.labor),
      );
    default:
  }

  final info = _fields[field];
  if (info == null) return _sentence(null, 'Confira o preço.');
  final (name, label, missing) = info;

  final invalid = state.fieldErrors[name];
  if (invalid != null) {
    return (
      field: name,
      text: '$label: $invalid',
      message: invalid,
      shortcut: null,
      always: true,
    );
  }

  final channel = calculation.channel;
  final adjusted = switch (name) {
    'packaging' => values.packaging,
    'commission' => values.commission,
    'tax' => values.tax,
    'fixedFee' => values.fixedFee,
    'margin' => values.margin,
    _ => null,
  };
  if (channel != null &&
      !channel.isConfigured &&
      _fromChannel.containsKey(name) &&
      adjusted == null) {
    return (
      field: name,
      text: _fromChannel[name]!,
      message: _zeroOrValue,
      shortcut: (
        label: 'Abrir canal',
        path: ChannelRoutes.edit(channel.id, 'commission'),
      ),
      always: false,
    );
  }

  // Sem sugestão da impressora, o valor se resolve no cadastro dela.
  final printer = calculation.printer;
  return (
    field: name,
    text: missing ?? '$label: preencha ou digite 0.',
    message: missing ?? _zeroOrValue,
    shortcut:
        name == 'averagePower' && printer != null && values.averagePower == null
        ? (
            label: 'Abrir impressora',
            path: PrinterRoutes.edit(printer.id, 'defaultPower'),
          )
        : null,
    always: false,
  );
}

/// A lista do que corrigir, sem repetição.
List<FormIssue> listIssues(SimulationFormState state) {
  final issues = [
    for (final issue in [
      ...state.calculation.costIssues,
      ...state.calculation.priceIssues,
    ])
      switch (issue) {
        SourceIssue() => _source(issue, state),
        CalculationIssue() => _calculation(issue, state),
      },
  ];
  final seen = <String>{};
  return [
    for (final issue in issues)
      if (seen.add(issue.text)) issue,
  ];
}
