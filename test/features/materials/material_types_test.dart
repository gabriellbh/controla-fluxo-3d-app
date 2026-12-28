import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/materials/presentation/types/material_type_detail_page.dart';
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

  Future<void> openTypes(WidgetTester tester) async {
    await openMaterials(tester, h, db);
    await tapOn(tester, find.text('Tipos'));
  }

  testWidgets('RF-M005-06: lista com custo, data e quantidade de rolos', (
    tester,
  ) async {
    final pla = db.addType('PLA', '120.000000');
    db.addRoll(pla);
    db.addRoll(pla);
    db.addType('ABS');
    final tpu = db.addType('TPU', '190.000000');
    db.addRoll(tpu, archived: true);
    await openTypes(tester);

    expect(find.text('R\$\u00a0120,00/kg'), findsOneWidget);
    expect(find.text('2 rolos · atualizado em 05/12/2026'), findsOneWidget);
    expect(find.text('Nenhum rolo · Sem custo padrão'), findsOneWidget);
    expect(
      find.text('1 rolo arquivado · atualizado em 05/12/2026'),
      findsOneWidget,
    );
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('RF-M005-09: sem tipo, oferece criar', (tester) async {
    await openTypes(tester);
    expect(find.text('Nenhum tipo de material'), findsOneWidget);
    expect(find.widgetWithText(CfButton, 'Novo tipo'), findsOneWidget);
  });

  testWidgets('RF-M005-06: cria um tipo, mostra por grama e abre o detalhe', (
    tester,
  ) async {
    await openTypes(tester);
    await tapOn(tester, find.widgetWithText(CfButton, 'Novo tipo'));
    await type(tester, 'Nome do tipo', '  Nylon ');
    await type(tester, 'Custo padrão por quilo (opcional)', '120');
    expect(find.textContaining('R\$\u00a00,1200/g'), findsOneWidget);
    await tapOn(tester, find.text('Salvar tipo'));

    expect(find.byType(MaterialTypeDetailPage), findsOneWidget);
    expect(find.text('Tipo salvo.'), findsOneWidget);
    final saved = db.types.values.single;
    expect((saved.name, saved.cost), ('Nylon', Decimal('120.000000')));
  });

  testWidgets('RF-M005-06: nome repetido aparece no campo', (tester) async {
    db.addType('PLA');
    await openTypes(tester);
    await tapOn(tester, find.byTooltip('Novo tipo'));
    await type(tester, 'Nome do tipo', 'pla');
    await tapOn(tester, find.text('Salvar tipo'));

    expect(find.text('Já existe um registro com estes dados.'), findsOneWidget);
    expect(db.types, hasLength(1));
  });

  testWidgets('RF-M005-06: nome obrigatório e custo acima do limite', (
    tester,
  ) async {
    await openTypes(tester);
    await tapOn(tester, find.byTooltip('Novo tipo'));
    await type(tester, 'Custo padrão por quilo (opcional)', '1000000000000');
    await tapOn(tester, find.text('Salvar tipo'));

    expect(find.text('Preencha este campo.'), findsOneWidget);
    expect(find.text('Informe um valor até 999.999.999.999.'), findsOneWidget);
    expect(db.writes, 0);
  });

  testWidgets('RF-M005-06: edita pelo detalhe e volta atualizado', (
    tester,
  ) async {
    db.addType('PLA', '120.000000');
    await openTypes(tester);
    await tapOn(tester, find.text('PLA'));
    expect(find.text('Cadastrado por Ana em 05/12/2026'), findsOneWidget);
    await tapOn(tester, find.text('Editar'));
    expect(find.widgetWithText(TextField, '120,00'), findsOneWidget);
    await type(tester, 'Custo padrão por quilo (opcional)', '');
    await tapOn(tester, find.text('Salvar tipo'));

    expect(find.byType(MaterialTypeDetailPage), findsOneWidget);
    expect(find.text('Sem custo padrão'), findsOneWidget);
    expect(db.types.values.single.cost, isNull);
  });

  testWidgets('RF-M005-06: cinco rolos recentes e ver todos', (tester) async {
    // Alta o bastante para a lista montar tudo.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pla = db.addType('PLA');
    for (var i = 1; i <= 7; i++) {
      db.addRoll(pla, color: 'Cor $i');
    }
    await openTypes(tester);
    await tapOn(tester, find.text('PLA'));

    expect(find.textContaining('PLA Cor'), findsNWidgets(5));
    expect(find.text('Ver todos os rolos'), findsOneWidget);
  });

  testWidgets('RF-M005-06: exclui o tipo sem rolo, com confirmação', (
    tester,
  ) async {
    db.addType('PLA');
    await openTypes(tester);
    await tapOn(tester, find.text('PLA'));
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir'));
    expect(find.text('Excluir PLA?'), findsOneWidget);
    expect(find.text('O tipo não pode ser recuperado.'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir tipo'));

    expect(find.byType(MaterialTypeDetailPage), findsNothing);
    expect(find.text('Nenhum tipo de material'), findsOneWidget);
    expect(db.types, isEmpty);
  });

  testWidgets('RF-M005-06: tipo em uso não é excluído e explica', (
    tester,
  ) async {
    db.addRoll(db.addType('PLA'), archived: true);
    await openTypes(tester);
    await tapOn(tester, find.text('PLA'));
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir'));
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir tipo'));

    expect(
      find.text(
        'Este tipo está em uso por rolos ou impressoras, inclusive '
        'arquivados, e não pode ser excluído.',
      ),
      findsOneWidget,
    );
    await tapOn(tester, find.widgetWithText(CfButton, 'Voltar'));
    expect(find.byType(MaterialTypeDetailPage), findsOneWidget);
    expect(db.types, hasLength(1));
  });

  testWidgets('CA-M003-04: falha ao excluir fica na tela', (tester) async {
    db.addType('PLA');
    await openTypes(tester);
    await tapOn(tester, find.text('PLA'));
    db.failWrite = AppErrorCode.unavailable;
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir'));
    await tapOn(tester, find.widgetWithText(CfButton, 'Excluir tipo'));

    expect(
      find.textContaining(AppErrorCode.unavailable.message),
      findsOneWidget,
    );
    expect(find.text('Tipo excluído.'), findsNothing);
  });

  testWidgets('CA-M003-07: lista, detalhe e formulário em 360 px a 200%', (
    tester,
  ) async {
    smallScreen(tester);
    db.addRoll(
      db.addType('Poliacetal reforçado com fibra', '999999999999'),
      color: 'Preto',
    );
    await openTypes(tester);
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Poliacetal reforçado com fibra'));
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Editar'));
    expect(tester.takeException(), isNull);
  });
}
