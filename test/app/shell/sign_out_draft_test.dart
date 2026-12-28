import 'package:controla_fluxo_3d/core/draft_store.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/login/login_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../features/auth/auth_app.dart';
import '../../features/auth/auth_fakes.dart';

/// Em memória: arquivo de verdade não avança no relógio dos testes de tela.
final class _Drafts implements DraftStore {
  _Drafts(this.kinds);

  final Set<(String, DraftKind)> kinds;

  @override
  Future<bool> exists(String account, DraftKind kind) async =>
      kinds.contains((account, kind));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('RN-M003-06: sair com rascunho avisa e só sai se confirmar', (
    tester,
  ) async {
    await pumpApp(tester, h, drafts: _Drafts({('u1', DraftKind.simulation)}));
    await tap(tester, 'Sair');
    expect(
      find.text(
        'Você tem um rascunho de simulação. '
        'Ele é apagado deste aparelho ao sair.',
      ),
      findsOneWidget,
    );
    await tap(tester, 'Continuar na conta');
    verifyNever(h.repository.signOut);

    await tap(tester, 'Sair');
    await tap(tester, 'Sair e apagar o rascunho');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(h.cleared, 1);
  });

  testWidgets('RN-M003-06: com os dois rascunhos, o aviso cita ambos', (
    tester,
  ) async {
    await pumpApp(
      tester,
      h,
      drafts: _Drafts({('u1', DraftKind.simulation), ('u1', DraftKind.sale)}),
    );
    await tap(tester, 'Sair');

    expect(
      find.text(
        'Você tem rascunhos de simulação e de venda. '
        'Eles são apagados deste aparelho ao sair.',
      ),
      findsOneWidget,
    );
    expect(find.text('Sair e apagar os rascunhos'), findsOneWidget);
  });

  testWidgets('RN-M003-06: rascunho de outra conta não pergunta', (
    tester,
  ) async {
    await pumpApp(tester, h, drafts: _Drafts({('outra', DraftKind.sale)}));
    await tap(tester, 'Sair');

    expect(find.byType(LoginPage), findsOneWidget);
  });
}
