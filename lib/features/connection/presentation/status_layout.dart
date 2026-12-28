import 'package:flutter/material.dart';

/// Conteúdo centralizado, que rola quando a fonte grande não cabe.
/// Visual provisório: o tema e os componentes chegam na spec 003.
class StatusLayout extends StatelessWidget {
  const StatusLayout({
    required this.title,
    this.icon,
    this.busy = false,
    this.lines = const [],
    this.actions = const [],
    super.key,
  });

  final String title;
  final IconData? icon;
  final bool busy;
  final List<String> lines;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 32),
                  const SizedBox(height: 12),
                ],
                Text(
                  title,
                  style: text.titleLarge,
                  textAlign: TextAlign.center,
                ),
                for (final line in lines) ...[
                  const SizedBox(height: 12),
                  Text(
                    line,
                    style: text.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (busy) ...[
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(
                    semanticsLabel: 'Verificando',
                  ),
                ],
                for (final action in actions) ...[
                  const SizedBox(height: 16),
                  action,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
