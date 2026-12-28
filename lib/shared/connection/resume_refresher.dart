import 'dart:async';

import 'package:flutter/widgets.dart';

/// Avisa quem está abaixo quando o aplicativo volta depois de 30 segundos ou
/// mais fora da tela (RF-M003-20).
class ResumeRefresher extends StatefulWidget {
  const ResumeRefresher({
    required this.child,
    this.clock = DateTime.now,
    super.key,
  });

  final Widget child;
  final DateTime Function() clock;

  static const minimumAway = Duration(seconds: 30);

  @override
  State<ResumeRefresher> createState() => _ResumeRefresherState();
}

class _ResumeRefresherState extends State<ResumeRefresher> {
  final _resumed = StreamController<void>.broadcast();
  late final AppLifecycleListener _lifecycle;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _hiddenAt = widget.clock(),
      onResume: () {
        final since = _hiddenAt;
        _hiddenAt = null;
        if (since != null &&
            widget.clock().difference(since) >= ResumeRefresher.minimumAway) {
          _resumed.add(null);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_resumed.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ResumeScope(resumed: _resumed.stream, child: widget.child);
}

class _ResumeScope extends InheritedWidget {
  const _ResumeScope({required this.resumed, required super.child});

  final Stream<void> resumed;

  @override
  bool updateShouldNotify(_ResumeScope old) => old.resumed != resumed;
}

/// Listas e detalhes se inscrevem aqui; formulários, não. Só a tela visível
/// atualiza.
class RefreshOnResume extends StatefulWidget {
  const RefreshOnResume({
    required this.onRefresh,
    required this.child,
    super.key,
  });

  final VoidCallback onRefresh;
  final Widget child;

  @override
  State<RefreshOnResume> createState() => _RefreshOnResumeState();
}

class _RefreshOnResumeState extends State<RefreshOnResume> {
  StreamSubscription<void>? _subscription;
  Stream<void>? _source;

  void _onResumed(void _) {
    // Aba escondida e tela coberta ficam como estão.
    if (!TickerMode.valuesOf(context).enabled) return;
    if (ModalRoute.of(context)?.isCurrent ?? true) widget.onRefresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final source = context
        .dependOnInheritedWidgetOfExactType<_ResumeScope>()
        ?.resumed;
    if (source == _source) return;
    unawaited(_subscription?.cancel());
    _source = source;
    _subscription = source?.listen(_onResumed);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
