import 'dart:async';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/load_sources.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_form_cubit.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_values.dart';
import 'package:controla_fluxo_3d/shared/forms/record_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../printers/printers_fakes.dart';
import 'simulations_app.dart';
import 'simulations_fakes.dart';

/// Os cadastros do exemplo da 007 no banco em memória.
typedef Seed = ({String pla, String printer, String shopee, String other});

Seed seed(SimulationWorld world) {
  final pla = world.materials.addType('PLA', '110.000000');
  final printer = world.printers.add(
    printerInput('A1 Mini', price: '2400.00', hours: 6000, power: '80.00'),
    isDefault: true,
  );
  final shopee = world.channels.add(
    channelInput('Shopee', basis: .perUnit),
    isDefault: true,
  );
  final other = world.channels.add(
    channelInput('Mercado Livre', commission: '18.00', margin: '20.00'),
  );
  world.settings
    ..fill()
    ..maintenance = (
      mode: .direct,
      costPerHour: Decimal('0.20'),
      monthlyBudget: null,
      monthlyHours: null,
    );
  return (pla: pla, printer: printer, shopee: shopee, other: other);
}

SimulationValues example(Seed ids) => SimulationValues(
  name: 'Suporte',
  printerId: ids.printer,
  channelId: ids.shopee,
  pieces: '4',
  printTime: (hours: '5', minutes: '30'),
  materials: [
    (savedLine: null, materialTypeId: ids.pla, rollId: null, weight: '120'),
  ],
  preparation: (hours: '0', minutes: '10'),
  finishing: (hours: '0', minutes: '10'),
  assembly: (hours: '0', minutes: '10'),
  extraCosts: '2,00',
);

LoadSources loader(SimulationWorld world) => LoadSources(
  printers: world.printers,
  types: world.materials.typeRepository,
  rolls: world.materials.rollRepository,
  channels: world.channels,
  settings: world.settings,
);

/// Gravação que só termina quando o teste manda.
class SlowSimulations extends FakeSimulations {
  final gate = Completer<void>();

  @override
  Future<String> create(SimulationSnapshot snapshot) async {
    await gate.future;
    return super.create(snapshot);
  }
}

void main() {
  late SimulationWorld world;
  late Seed ids;
  late SimulationFormCubit cubit;

  Future<SimulationFormCubit> build([FakeSimulations? repository]) async =>
      SimulationFormCubit(
        sources: await loader(world)(),
        initial: example(ids),
        load: loader(world),
        simulations: repository ?? world.simulations,
        changes: world.materials.changes,
      );

  setUp(() async {
    world = SimulationWorld(SessionHarness());
    ids = seed(world);
    cubit = await build();
  });

  tearDown(() => cubit.close());

  String? price() => cubit.state.calculation.quote?.suggested.price.value;

  test('CA-M008-01: calcula ao abrir, com Impressão aberta', () {
    expect(price(), '28.4');
    expect(cubit.state.openSections, {SimulationSection.print});
    expect(cubit.state.form.dirty, isFalse);
  });

  test('RF-M008-04: ajustar e voltar ao sugerido', () {
    cubit.change(
      cubit.state.values.copyWith(averagePower: const Adjustment('120')),
    );
    expect(cubit.state.calculation.batch.averagePower, Decimal('120.00'));
    expect(cubit.state.form.dirty, isTrue);

    cubit.change(cubit.state.values.copyWith(averagePower: null));
    expect(cubit.state.calculation.batch.averagePower, Decimal('80.00'));
    expect(price(), '28.4');
  });

  test('RF-M008-04: a sugestão que muda vale sem ajuste, e não vale com '
      'ajuste', () async {
    world.channels.channels[ids.shopee] = (
      name: 'Shopee',
      input: channelInput('Shopee', basis: .perUnit, commission: '20.00'),
      version: 2,
      isDefault: true,
      archived: false,
    );
    cubit.change(cubit.state.values.copyWith(tax: const Adjustment('1,00')));
    await cubit.refreshSources();

    expect(cubit.state.calculation.terms.commission, Decimal('20.00'));
    expect(cubit.state.calculation.terms.tax, Decimal('1.00'));
    expect(cubit.state.calculation.suggestions.tax, Decimal('6.00'));
  });

  test('CA-M008-06: trocar o canal com ajuste avisa, e desfazer restaura', () {
    cubit.change(
      cubit.state.values.copyWith(commission: const Adjustment('10')),
    );
    final before = price();

    cubit.changeChannel(ids.other);
    expect(cubit.state.values.commission, isNull);
    expect(cubit.state.channelUndo!.channelName, 'Mercado Livre');
    expect(cubit.state.calculation.terms.commission, Decimal('18.00'));

    cubit.change(cubit.state.values.copyWith(pieces: '2'));
    cubit.undoChannel();
    expect(cubit.state.values.channelId, ids.shopee);
    expect(cubit.state.values.commission, const Adjustment('10'));
    expect(cubit.state.values.pieces, '2');
    expect(cubit.state.channelUndo, isNull);
    cubit.change(cubit.state.values.copyWith(pieces: '4'));
    expect(price(), before);
  });

  test('CA-M008-06: sem ajuste, trocar não avisa', () {
    cubit.changeChannel(ids.other);
    expect(cubit.state.channelUndo, isNull);
  });

  test('RF-M008-05: mexer nas taxas depois da troca descarta o desfazer', () {
    cubit.change(cubit.state.values.copyWith(margin: const Adjustment('10')));
    cubit.changeChannel(ids.other);
    cubit.change(cubit.state.values.copyWith(tax: const Adjustment('2')));
    expect(cubit.state.channelUndo, isNull);
  });

  test('RN-M008-04: mudar um cadastro no aplicativo relê', () async {
    world.settings.energy = (
      tariff: Decimal('1.000000'),
      updatedOn: '2026-12-29',
      notes: null,
    );
    world.materials.changes.publish('settings', 'x');
    await pumpEventQueue();
    expect(cubit.state.calculation.batch.energyTariff, Decimal('1.000000'));
    expect(cubit.state.sourcesStatus, SourcesStatus.ready);
  });

  test('RN-M008-04: releitura com falha mantém os valores e avisa', () async {
    world.printers.failRead = AppErrorCode.unavailable;
    await cubit.refreshSources();
    expect(cubit.state.sourcesStatus, SourcesStatus.stale);
    expect(price(), '28.4');

    world.printers.failRead = null;
    await cubit.refreshSources();
    expect(cubit.state.sourcesStatus, SourcesStatus.ready);
  });

  test('RF-M008-01: abrir e fechar seções', () {
    cubit
      ..toggle(SimulationSection.print)
      ..open(SimulationSection.channel)
      ..open(SimulationSection.channel);
    expect(cubit.state.openSections, {SimulationSection.channel});
  });

  test('RF-M008-09: texto inválido vira pendência do campo', () {
    cubit.change(cubit.state.values.copyWith(pieces: '0'));
    expect(
      cubit.state.fieldErrors['pieces'],
      'Informe um valor maior que zero.',
    );
    expect(cubit.state.calculation.cost, isNull);
  });

  test('RN-M008-01: com pendência, nada é enviado', () {
    cubit.change(cubit.state.values.copyWith(pieces: ''));
    expect(cubit.save(SimulationStatus.approved), isFalse);
    expect(world.simulations.writes, 0);
  });

  test('CA-M008-14: mudar um cadastro no instante do envio não altera o que é '
      'gravado', () async {
    final slow = SlowSimulations();
    await cubit.close();
    cubit = await build(slow);

    expect(cubit.save(SimulationStatus.approved), isTrue);
    world.settings.energy = (
      tariff: Decimal('9.000000'),
      updatedOn: '2026-12-29',
      notes: null,
    );
    await cubit.refreshSources();
    expect(price(), isNot('28.4'));
    slow.gate.complete();
    await pumpEventQueue();

    final sent = slow.created.single;
    expect(sent.costing.energyTariff, Decimal('0.950000'));
    expect(sent.costing.quote.suggested.price, Decimal('28.4'));
    expect(sent.details.status, SimulationStatus.approved);
    expect(cubit.state.form.outcome, FormOutcome.saved);
  });

  test('RF-M008-12: sem nome, o erro é do campo e nada é enviado', () async {
    cubit.change(cubit.state.values.copyWith(name: ' '));
    cubit.save(SimulationStatus.underReview);
    await pumpEventQueue();
    expect(cubit.state.form.errors, contains('name'));
    expect(world.simulations.writes, 0);
  });

  test('CA-M008-02: item que sumiu ao salvar relê os cadastros', () async {
    world.simulations.failWrite = AppErrorCode.missingReference;
    cubit.save(SimulationStatus.underReview);
    world.materials.types.remove(ids.pla);
    await pumpEventQueue();

    expect(cubit.state.form.outcome, FormOutcome.failed);
    expect(cubit.state.calculation.materials.single.type, isNull);
  });
}
