import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/components/cf_nav_bar.dart';
import '../../shared/connection/resume_refresher.dart';
import '../theme/app_dimens.dart';

/// Uma aba: onde começa e como se apresenta.
typedef ShellTab = ({
  String path,
  CfNavItem item,
  GlobalKey<NavigatorState> navigator,
  GlobalKey<TabRootState> root,
});

/// Barra inferior sobre as pilhas das abas. Com uma só aba, não há barra
/// (RF-M003-06).
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, required this.tabs, super.key});

  final StatefulNavigationShell shell;
  final List<ShellTab> tabs;

  /// Tocar na aba atual volta à primeira tela dela; já nela, ao topo
  /// (RF-M003-02).
  void _select(BuildContext context, int index) {
    if (index != shell.currentIndex) return shell.goBranch(index);
    final tab = tabs[index];
    final atRoot =
        !(tab.navigator.currentState?.canPop() ?? false) &&
        GoRouter.of(context).state.matchedLocation == tab.path;
    if (atRoot) {
      tab.root.currentState?.scrollToTop(context);
    } else {
      shell.goBranch(index, initialLocation: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ResumeRefresher(child: shell),
    bottomNavigationBar: tabs.length < 2
        ? null
        : CfNavBar(
            items: [for (final tab in tabs) tab.item],
            currentIndex: shell.currentIndex,
            onSelected: (index) => _select(context, index),
          ),
  );
}

/// Primeira tela de uma aba. A lista sem controller próprio usa o daqui, o que
/// permite levá-la ao topo.
class TabRoot extends StatefulWidget {
  const TabRoot({required this.child, super.key});

  final Widget child;

  @override
  State<TabRoot> createState() => TabRootState();
}

class TabRootState extends State<TabRoot> {
  final _scroll = ScrollController();

  void scrollToTop(BuildContext context) {
    if (!_scroll.hasClients) return;
    final duration = AppMotion.of(context, AppMotion.sheet);
    if (duration == Duration.zero) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: duration, curve: AppMotion.curve);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PrimaryScrollController(controller: _scroll, child: widget.child);
}
