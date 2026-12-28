import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import 'materials_app.dart';
import 'materials_fakes.dart';

void main() {
  late SessionHarness h;
  late FakeMaterials db;

  setUp(() {
    h = SessionHarness();
    db = FakeMaterials();
  });

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(WidgetTester tester) => openMaterials(tester, h, db);

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  void seed() {
    final pla = db.addType('PLA');
    final tpu = db.addType('TPU');
    db.addRoll(
      pla,
      brand: 'Nortefil',
      color: 'Preto',
      shipping: '10.00',
      date: '2026-12-01',
    );
    db.addRoll(pla, brand: 'Camada', color: 'Azul', weight: '750.00');
    db.addRoll(tpu, color: 'Cinza', archived: true);
  }

  testWidgets('RF-M005-02: linha com custos, peso e as duas formas da data', (
    tester,
  ) async {
    tall(tester);
    seed();
    await open(tester);

    expect(find.text('PLA Preto'), findsOneWidget);
    expect(find.text('Nortefil · 1.000\u00a0g'), findsOneWidget);
    expect(find.text('R\$\u00a00,1100/g'), findsOneWidget);
    expect(find.text('R\$\u00a0110,00 no total'), findsOneWidget);
    expect(find.text('Comprado em 01/12/2026'), findsOneWidget);
    expect(find.text('R\$\u00a00,1333/g'), findsOneWidget);
    expect(find.text('Cadastrado em 05/12/2026'), findsOneWidget);
    // Abre em ativos.
    expect(find.text('TPU Cinza'), findsNothing);
  });

  testWidgets('RF-M005-02: busca por marca ou cor', (tester) async {
    seed();
    await open(tester);
    await search(tester, 'camada');
    expect(find.text('PLA Azul'), findsOneWidget);
    expect(find.text('PLA Preto'), findsNothing);

    await search(tester, 'zzz');
    expect(find.text('Nenhum rolo com esses filtros'), findsOneWidget);
    await tapOn(tester, find.text('Limpar filtros'));
    expect(find.text('PLA Preto'), findsOneWidget);
  });

  testWidgets('RF-M005-02: filtra, conta os ativos e limpa', (tester) async {
    tall(tester);
    seed();
    await open(tester);
    await tapOn(tester, find.text('Filtros'));
    await tapOn(tester, find.widgetWithText(CfChip, 'Arquivados'));
    await tapOn(tester, find.widgetWithText(CfChip, 'TPU'));
    await tapOn(tester, find.widgetWithText(CfChip, 'Menor custo por grama'));
    await tapOn(tester, find.text('Ver rolos'));

    expect(find.text('Filtros: 2'), findsOneWidget);
    expect(find.text('TPU Cinza'), findsOneWidget);
    expect(find.text('Arquivado'), findsOneWidget);
    expect(find.text('PLA Preto'), findsNothing);

    await tapOn(tester, find.text('Filtros: 2'));
    await tapOn(tester, find.text('Limpar'));
    expect(find.text('Filtros'), findsOneWidget);
    expect(find.text('PLA Preto'), findsOneWidget);
  });

  testWidgets('RF-M005-02: sem os tipos, o filtro de tipo fica desativado', (
    tester,
  ) async {
    seed();
    await open(tester);
    db.failRead = AppErrorCode.unavailable;
    await tapOn(tester, find.text('Filtros'));

    expect(find.text('Não foi possível carregar os tipos.'), findsOneWidget);
    final chip = tester.widget<CfChip>(
      find.widgetWithText(CfChip, 'Todos os tipos'),
    );
    expect(chip.onTap, isNull);
    expect(find.widgetWithText(CfChip, 'Arquivados'), findsOneWidget);
  });

  testWidgets('RF-M005-06: ver todos os rolos abre a lista filtrada', (
    tester,
  ) async {
    tall(tester);
    seed();
    await open(tester);
    for (var time = 0; time < 2; time++) {
      await tapOn(tester, find.text('Tipos'));
      await tapOn(tester, find.text('TPU').first);
      await tapOn(tester, find.text('Ver todos os rolos'));

      expect(find.text('Filtros: 2'), findsOneWidget);
      expect(find.text('TPU Cinza'), findsOneWidget);
      expect(find.text('PLA Preto'), findsNothing);
    }
  });

  testWidgets('RF-M005-02: sem rolo ativo, oferece criar', (tester) async {
    await open(tester);
    expect(find.text('Nenhum rolo ativo'), findsOneWidget);
    expect(find.widgetWithText(CfButton, 'Novo rolo'), findsOneWidget);
    expect(find.byTooltip('Novo rolo'), findsOneWidget);
  });

  testWidgets('RF-M005-01: cada visão guarda o próprio estado', (tester) async {
    seed();
    await open(tester);
    await search(tester, 'camada');
    await tapOn(tester, find.text('Tipos'));
    await tapOn(tester, find.text('Rolos'));

    expect(find.widgetWithText(TextField, 'camada'), findsOneWidget);
    expect(find.text('PLA Preto'), findsNothing);
  });

  testWidgets('CA-M003-07: lista e filtros em 360 px a 200%', (tester) async {
    smallScreen(tester);
    final type = db.addType('Poliacetal reforçado com fibra');
    db.addRoll(
      type,
      brand: 'Fabricante de nome muito comprido',
      color: 'Azul petróleo translúcido',
      weight: '999999.99',
      price: '999999.99',
      shipping: '999999.99',
    );
    await open(tester);
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Filtros'));
    expect(tester.takeException(), isNull);
  });

  test('RF-M005-02: ordem e "ativos" não contam como filtro', () {
    expect(const RollFilters(sort: RollSort.costAsc).activeCount, 0);
    expect(const RollFilters(status: RollStatus.all).activeCount, 1);
  });
}
