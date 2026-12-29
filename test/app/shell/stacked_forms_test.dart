// PM8: um formulário de Simulações (no navegador raiz) abre por `push` os
// formulários que pertencem à aba "Mais". As rotas abaixo têm a mesma forma das
// reais, em todas as profundidades usadas pelos atalhos da 008.
import 'package:controla_fluxo_3d/app/area_routes.dart';
import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_app.dart';
import '../../features/auth/auth_fakes.dart';

const _id = '0b6e4c1a-9f3d-4a2b-8c7e-5d1f2a3b4c5d';

/// Atalho → o que o formulário de destino mostra.
const _shortcuts = {
  '/settings/energy?focus=tariff': 'Energia',
  '/printers/$_id/edit?focus=acquisition': 'Editar impressora',
  '/materials/types/$_id/edit': 'Editar tipo',
  '/materials/new': 'Novo rolo',
  '/settings/channels/$_id/edit?focus=commission': 'Editar canal',
};

Widget _form(String title) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: const TextField(),
);

/// Conta quantas vezes o formulário de Simulações foi criado.
class _Simulation extends StatefulWidget {
  const _Simulation(this.onCreate);

  final VoidCallback onCreate;

  @override
  State<_Simulation> createState() => _SimulationState();
}

class _SimulationState extends State<_Simulation> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nova simulação')),
    body: ListView(
      children: [
        const TextField(),
        for (final location in _shortcuts.keys)
          TextButton(
            onPressed: () => context.push(location),
            child: Text(location),
          ),
      ],
    ),
  );
}

void main() {
  late SessionHarness h;
  var created = 0;

  setUp(() {
    h = SessionHarness();
    created = 0;
  });

  AppArea area(
    String label,
    String path,
    AreaPlace place,
    List<RouteBase> Function(GlobalKey<NavigatorState> root) routes,
  ) => AppArea(
    path: path,
    label: label,
    icon: AppIcons.products,
    place: place,
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => context.push('$path/new'),
        child: Text('Abrir $label'),
      ),
    ),
    routes: routes,
  );

  GoRoute form(GlobalKey<NavigatorState> root, String path, String title) =>
      formRoute(root, path: path, builder: (context, state) => _form(title));

  GoRoute record(List<RouteBase> routes) => recordRoute(
    missingTitle: 'Não existe',
    backLabel: 'Ver a lista',
    listPath: '/',
    builder: (context, id) => const Scaffold(body: Text('Detalhe')),
    routes: routes,
  );

  List<AppArea> areas() => [
    area(
      'Simulações',
      '/simulations',
      AreaPlace.tab,
      (root) => [
        formRoute(
          root,
          path: 'new',
          builder: (context, state) => _Simulation(() => created++),
        ),
      ],
    ),
    area(
      'Impressoras',
      '/printers',
      AreaPlace.more,
      (root) => [
        record([form(root, 'edit', 'Editar impressora')]),
      ],
    ),
    area(
      'Materiais',
      '/materials',
      AreaPlace.more,
      (root) => [
        form(root, 'new', 'Novo rolo'),
        pageRoute(
          path: 'types',
          builder: (context, state) => const Scaffold(body: Text('Tipos')),
          routes: [
            record([form(root, 'edit', 'Editar tipo')]),
          ],
        ),
      ],
    ),
    area(
      'Configurações',
      '/settings',
      AreaPlace.more,
      (root) => [
        form(root, 'energy', 'Energia'),
        pageRoute(
          path: 'channels',
          builder: (context, state) => const Scaffold(body: Text('Canais')),
          routes: [
            record([form(root, 'edit', 'Editar canal')]),
          ],
        ),
      ],
    ),
  ];

  testWidgets(
    'RF-M008-06: o formulário de "Mais" abre por cima e a volta mantém o '
    'estado do primeiro',
    (tester) async {
      await pumpApp(tester, h, areas: areas());
      await tester.tap(find.text('Abrir Simulações'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '46,4');

      for (final MapEntry(key: location, value: title) in _shortcuts.entries) {
        await tester.tap(find.text(location));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget, reason: location);
        expect(tester.takeException(), isNull, reason: location);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Nova simulação'), findsOneWidget, reason: location);
        expect(find.text('46,4'), findsOneWidget, reason: location);
        expect(tester.takeException(), isNull, reason: location);
      }
      expect(created, 1);

      // A aba de baixo continua sendo Simulações.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Abrir Simulações'), findsOneWidget);
      expect(tester.widget<CfNavBar>(find.byType(CfNavBar)).currentIndex, 0);
    },
  );
}
