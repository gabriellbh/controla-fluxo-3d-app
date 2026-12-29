import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/core/open_forms.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/forms/record_form_cubit.dart';
import 'package:controla_fluxo_3d/shared/forms/record_form_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late RecordFormCubit<String> cubit;

  setUp(
    () =>
        cubit = RecordFormCubit<String>(initial: '', save: (_, _) async => ''),
  );
  tearDown(() => cubit.close());

  Future<void> open(
    WidgetTester tester, {
    Future<bool> Function(BuildContext context)? onLeave,
    bool edgeToEdge = false,
    bool actions = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecordFormScaffold<String>(
                  cubit: cubit,
                  forms: OpenForms(),
                  texts: (
                    title: 'Teste',
                    submit: 'Salvar',
                    saved: '',
                    failed: '',
                    unknown: '',
                  ),
                  onSaved: (_, _) {},
                  onDeleted: (_) {},
                  onViewList: (_) {},
                  onLeave: onLeave,
                  edgeToEdge: edgeToEdge,
                  actions: actions
                      ? (_, _) => [
                          CfButton(label: 'Um', onPressed: () {}),
                          CfButton(label: 'Dois', onPressed: () {}),
                        ]
                      : null,
                  fields: (_, _) => const [Text('campo')],
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('RF-M008-14: onLeave decide se a tela fecha', (tester) async {
    var leave = false;
    await open(tester, onLeave: (_) async => leave);
    cubit.change('digitado');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('campo'), findsOneWidget);
    expect(find.text('Sair sem salvar?'), findsNothing);

    leave = true;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('campo'), findsNothing);
  });

  testWidgets('RF-M008-12: mais de um botão no rodapé e campos até a borda', (
    tester,
  ) async {
    await open(tester, actions: true, edgeToEdge: true);
    expect(find.text('Um'), findsOneWidget);
    expect(find.text('Dois'), findsOneWidget);
    expect(find.text('Salvar'), findsNothing);
    expect(tester.getTopLeft(find.text('campo')).dx, 0);
  });
}
