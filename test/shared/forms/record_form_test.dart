import 'package:controla_fluxo_3d/app/sample/sample_area.dart';
import 'package:controla_fluxo_3d/app/sample/sample_form_page.dart';
import 'package:controla_fluxo_3d/app/sample/sample_repository.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../features/auth/auth_app.dart';
import '../../features/auth/auth_fakes.dart';

const _notSaved = 'O registro não foi salvo.';

void main() {
  late SessionHarness h;
  late SampleRepository repository;

  setUp(() {
    h = SessionHarness();
    // A amostra nasce sem preço, que é obrigatório.
    repository = SampleRepository(RecordChanges());
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(CfField, label),
    matching: find.byType(TextField),
  );

  /// Abre a amostra em "Mais" e o formulário [button].
  Future<void> open(WidgetTester tester, {String button = 'Editar'}) async {
    await pumpApp(
      tester,
      h,
      areas: [sampleArea(h.forms, repository: repository)],
    );
    await tap(tester, find.text('Formulário de amostra'));
    await tap(tester, find.widgetWithText(CfButton, button));
  }

  Future<void> save(WidgetTester tester) =>
      tap(tester, find.text('Salvar registro'));

  Future<void> fillPrice(WidgetTester tester) async {
    await tester.enterText(field('Preço'), '100');
    await tester.pump();
  }

  testWidgets('RN-M003-04: salvo, avisa e volta ao detalhe atualizado', (
    tester,
  ) async {
    await open(tester);
    await fillPrice(tester);
    await save(tester);

    expect(find.byType(SampleFormPage), findsNothing);
    expect(find.text('Registro salvo.'), findsOneWidget);
    expect(find.text('R\$\u00a0100,00'), findsOneWidget);
  });

  testWidgets('RF-M003-22: o foco vai ao primeiro erro', (tester) async {
    await open(tester, button: 'Novo');
    await tap(tester, find.text('Salvar registro'));

    expect(find.text('Preencha este campo.'), findsNWidgets(2));
    expect(tester.widget<TextField>(field('Nome')).focusNode!.hasFocus, isTrue);
    expect(repository.saves, 0);
  });

  testWidgets('RN-M003-03: salvando, o botão bloqueia e a tela não fecha', (
    tester,
  ) async {
    await open(tester);
    repository.delay = const Duration(seconds: 3);
    await fillPrice(tester);
    await tester.tap(find.text('Salvar registro'));
    await tester.pump();
    await tester.tap(find.text('Salvar registro'));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(SampleFormPage), findsOneWidget);
    expect(find.text('Sair sem salvar?'), findsNothing);
    expect(repository.saves, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(SampleFormPage), findsNothing);
    // O detalhe relê o registro, com a mesma demora.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('CA-M003-04: sem rede, não há sucesso e o digitado fica', (
    tester,
  ) async {
    repository.fault = SampleFault.offline;
    await open(tester);
    await fillPrice(tester);
    await save(tester);

    expect(find.textContaining(_notSaved), findsOneWidget);
    expect(find.text('Registro salvo.'), findsNothing);
    expect(find.widgetWithText(TextField, '100'), findsOneWidget);
    repository.fault = SampleFault.none;
    await tap(tester, find.text('Tentar salvar de novo'));
    expect(find.text('Registro salvo.'), findsOneWidget);
  });

  testWidgets('RF-M003-03: resultado desconhecido oferece a lista ou voltar', (
    tester,
  ) async {
    repository.fault = SampleFault.unknown;
    await open(tester);
    await fillPrice(tester);
    await save(tester);
    expect(find.text('Não sabemos se o registro foi salvo'), findsOneWidget);
    await tap(tester, find.text('Voltar ao formulário'));
    expect(find.byType(SampleFormPage), findsOneWidget);

    await save(tester);
    await tap(tester, find.text('Conferir na lista'));
    expect(find.byType(SampleFormPage), findsNothing);
  });

  testWidgets('CA-M003-03: conflito, continuar vendo e recarregar', (
    tester,
  ) async {
    await open(tester);
    await fillPrice(tester);
    repository.changeElsewhere();
    await save(tester);
    expect(find.text('Outra pessoa alterou este registro'), findsOneWidget);
    await tap(tester, find.text('Continuar vendo'));
    await save(tester);
    expect(find.text('Outra pessoa alterou este registro'), findsOneWidget);

    await tap(tester, find.text('Recarregar'));
    expect(find.widgetWithText(TextField, 'PLA preto (web)'), findsOneWidget);
    expect(find.widgetWithText(TextField, '100'), findsNothing);
  });

  testWidgets('RF-M003-05: excluído durante a edição, avisa e volta', (
    tester,
  ) async {
    await open(tester);
    await fillPrice(tester);
    repository.deleteElsewhere();
    await save(tester);

    expect(find.text('Este registro foi excluído.'), findsOneWidget);
    expect(find.byType(SampleFormPage), findsNothing);
  });

  testWidgets('RF-M003-03: sair alterado pergunta, pelo botão e pelo gesto', (
    tester,
  ) async {
    await open(tester);
    await fillPrice(tester);
    expect(h.forms.hasDirty, isTrue);

    await tap(tester, find.byTooltip('Fechar'));
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tap(tester, find.text('Continuar editando'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Descartar e sair'));

    expect(find.byType(SampleFormPage), findsNothing);
    expect(h.forms.hasOpen, isFalse);
  });

  testWidgets('RF-M003-03: voltar fecha primeiro a folha, depois a tela', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('23/12/2026'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SampleFormPage), findsOneWidget);

    // Sem alteração, sai sem perguntar.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SampleFormPage), findsNothing);
  });

  testWidgets('RF-M003-05: detalhe excluído tem tela e volta', (tester) async {
    repository.deleteElsewhere();
    await pumpApp(
      tester,
      h,
      areas: [sampleArea(h.forms, repository: repository)],
    );
    await tap(tester, find.text('Formulário de amostra'));

    expect(find.text('Este registro não existe mais'), findsOneWidget);
    expect(find.text('Criar outro'), findsOneWidget);
  });

  testWidgets('CA-M003-07: o formulário em 360 px com fonte em 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    repository.fault = SampleFault.offline;
    await open(tester);
    await fillPrice(tester);
    await save(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M002-07: sessão expirada mantém o formulário como estava', (
    tester,
  ) async {
    await open(tester);
    await fillPrice(tester);
    when(h.repository.currentSession).thenReturn(null);
    h.events.add(AuthEvent.sessionEnded);
    await tester.pumpAndSettle();

    expect(find.text('Entre de novo para continuar'), findsOneWidget);
    expect(find.text('Editar registro'), findsOneWidget);
    // O campo perdeu o foco para a folha e ganhou as casas.
    expect(find.widgetWithText(TextField, '100,00'), findsOneWidget);
  });

  testWidgets('CA-M003-06: cadastro feito só com ações do leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester, button: 'Novo');
    Future<void> act(Pattern label) async {
      tester.semantics.tap(find.semantics.byLabel(label).first);
      await tester.pumpAndSettle();
    }

    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await act('Salvar registro');
    expect(find.semantics.byLabel('Preencha este campo.'), findsAtLeast(1));

    await tester.enterText(field('Nome'), 'PETG azul');
    await fillPrice(tester);
    await act('Salvar registro');

    expect(find.text('Registro salvo.'), findsOneWidget);
    expect(repository.saves, 1);
    semantics.dispose();
  });
}
