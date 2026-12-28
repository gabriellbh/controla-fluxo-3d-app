import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Barra inferior. Formulários abrem fora dela, em tela cheia (RF-M003-04).
class CfNavBar extends StatelessWidget {
  const CfNavBar({required this.currentIndex, required this.onSelected, super.key});

  final int currentIndex;

  /// Também é chamado ao tocar na aba atual, para voltar ao topo dela.
  final ValueChanged<int> onSelected;

  static const _items = [
    (AppIcons.home, 'Início'),
    (AppIcons.simulations, 'Simulações'),
    (AppIcons.sales, 'Vendas'),
    (AppIcons.products, 'Produtos'),
    (AppIcons.more, 'Mais'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surfaceNav,
      shape: Border(top: BorderSide(color: c.border)),
      child: SafeArea(
        top: false,
        child: AppMaxTextScale(
          max: AppTextScale.nav,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(child: _item(context, i, i == currentIndex)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int index, bool selected) {
    final c = context.colors;
    final (icon, label) = _items[index];
    final color = selected ? c.highlight : c.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: () => onSelected(index),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Container(
                width: 56,
                height: 30,
                decoration: ShapeDecoration(
                  color: selected ? c.highlightSoft : Colors.transparent,
                  shape: const StadiumBorder(),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              Text(
                label,
                maxLines: 1,
                style: AppText.nav.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
