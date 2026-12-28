import 'package:controla_fluxo_3d/app/localization.dart';
import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/fields/date_field.dart';
import 'package:controla_fluxo_3d/shared/fields/decimal_field.dart';
import 'package:controla_fluxo_3d/shared/fields/decimal_field_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, List<Widget> fields) =>
    tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: appLocale,
        supportedLocales: const [appLocale],
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: ListView(children: fields)),
      ),
    );

/// Uma tecla por vez, como no teclado do aparelho.
Future<void> _type(
  WidgetTester tester,
  TextEditingController controller,
  String keys,
) async {
  for (final key in keys.split('')) {
    final value = controller.value;
    final at = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: value.text.replaceRange(at.start, at.end, key),
        selection: TextSelection.collapsed(offset: at.start + 1),
      ),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('CA-M003-02: digitar 1234,5 mostra R\$ 1.234,50 e vale 1234.50', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final price = DecimalFieldController(decimals: 2);
    addTearDown(price.dispose);
    await _pump(tester, [
      DecimalField.money(label: 'Preço', controller: price),
      const TextField(),
    ]);

    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await _type(tester, price, '1234.5');
    expect(price.text, '1234,5');
    await tester.tap(find.byType(TextField).last);
    await tester.pump();

    expect(price.text, '1.234,50');
    expect(find.text(r'R$'), findsOneWidget);
    expect(price.decimal, Decimal('1234.50'));
  });

  testWidgets('RF-M003-18: entrar em um decimal preenchido seleciona tudo', (
    tester,
  ) async {
    final price = DecimalFieldController(decimals: 2, value: Decimal('1234.5'));
    addTearDown(price.dispose);
    await _pump(tester, [
      DecimalField.money(label: 'Preço', controller: price),
    ]);

    await tester.tap(find.byType(TextField));
    await tester.pump();

    expect(price.text, '1234,50');
    expect(
      price.selection,
      const TextSelection(baseOffset: 0, extentOffset: 7),
    );
  });

  testWidgets('RF-M003-15: campo inteiro ignora o ponto digitado', (
    tester,
  ) async {
    final hours = DecimalFieldController(decimals: 0);
    addTearDown(hours.dispose);
    await _pump(tester, [
      DecimalField(label: 'Vida útil', controller: hours, unit: 'h'),
    ]);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _type(tester, hours, '6.000');

    expect(hours.text, '6000');
  });

  testWidgets('RF-M003-22: opcional é marcado e o erro fica junto', (
    tester,
  ) async {
    final weight = DecimalFieldController(decimals: 2);
    addTearDown(weight.dispose);
    await _pump(tester, [
      DecimalField.weight(
        label: 'Peso',
        controller: weight,
        optional: true,
        error: 'Informe um número válido.',
      ),
    ]);

    expect(find.text('Peso (opcional)'), findsOneWidget);
    expect(find.text('Informe um número válido.'), findsOneWidget);
    expect(find.text('g'), findsOneWidget);
  });

  testWidgets('RF-M003-16: a data abre em pt-BR e o opcional pode ser limpo', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    String? date = '2026-12-23';
    await _pump(tester, [
      StatefulBuilder(
        builder: (context, setState) => DateField(
          label: 'Compra',
          value: date,
          optional: true,
          onChanged: (value) => setState(() => date = value),
        ),
      ),
    ]);

    expect(find.text('23/12/2026'), findsOneWidget);
    await tester.tap(find.text('23/12/2026'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.textContaining('dezembro'), findsWidgets);
    await tester.tap(find.text('24'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(date, '2026-12-24');

    await tester.tap(find.byTooltip('Limpar data'));
    await tester.pump();
    expect(date, isNull);
    expect(find.text('Escolher'), findsOneWidget);
  });

  testWidgets('RF-M003-16: data obrigatória não oferece limpar', (
    tester,
  ) async {
    await _pump(tester, [
      DateField(label: 'Data', value: '2026-12-23', onChanged: (_) {}),
    ]);

    expect(find.byTooltip('Limpar data'), findsNothing);
  });

  testWidgets('RF-M003-17: no iOS o teclado numérico ganha "Avançar"', (
    tester,
  ) async {
    final first = DecimalFieldController(decimals: 2);
    final second = DecimalFieldController(decimals: 2);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await _pump(tester, [
      DecimalField.money(label: 'Um', controller: first),
      DecimalField.money(label: 'Dois', controller: second),
    ]);
    expect(find.byTooltip('Avançar'), findsNothing);

    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.tap(find.byTooltip('Avançar'));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField).last).focusNode!.hasFocus,
      isTrue,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('RF-M003-17: o campo em edição não fica sob o teclado', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controllers = [for (var i = 0; i < 6; i++) TextEditingController()];
    addTearDown(() {
      for (final controller in controllers) {
        controller.dispose();
      }
    });
    await _pump(tester, [
      for (var i = 0; i < 6; i++)
        CfField(label: 'Campo $i', controller: controllers[i]),
    ]);

    await tester.tap(find.byType(TextField).last);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(TextField).last).bottom, lessThan(340));
  });

  testWidgets('RF-M003-15: CfField limita, sugere e desliga a correção', (
    tester,
  ) async {
    final email = TextEditingController();
    addTearDown(email.dispose);
    await _pump(tester, [
      CfField(
        label: 'E-mail',
        controller: email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        maxLength: 5,
        autocorrect: false,
      ),
    ]);

    await tester.enterText(find.byType(TextField), 'abcdefgh');

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(email.text, 'abcde');
    expect(field.keyboardType, TextInputType.emailAddress);
    expect(field.autofillHints, [AutofillHints.email]);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });
}
