import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../shared/components/components.dart';
import '../../domain/photo.dart';

/// O recorte escolhido, ou `null` se a pessoa desiste.
Future<PhotoCrop?> openCrop(BuildContext context, PreparedPhoto photo) =>
    Navigator.of(context).push<PhotoCrop>(
      MaterialPageRoute(builder: (_) => CropPage(photo: photo)),
    );

const _maxZoom = 4.0;
const _zoomStep = 1.25;

/// Quadrado fixo sobre a foto. Os botões fazem o mesmo que os gestos
/// (RNF-M003-03).
class CropPage extends StatefulWidget {
  const CropPage({required this.photo, super.key});

  final PreparedPhoto photo;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  final _transform = TransformationController();

  /// O lado do quadrado e o tamanho da foto cobrindo-o.
  double _side = 0;
  Size _child = Size.zero;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _layout(double side) {
    if (side == _side) return;
    _side = side;
    final photo = widget.photo;
    final cover = side / min(photo.width, photo.height);
    _child = Size(photo.width * cover, photo.height * cover);
    _set(1, (side - _child.width) / 2, (side - _child.height) / 2);
  }

  /// Sem sair da foto.
  void _set(double scale, double x, double y) {
    _transform.value = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(0, 3, x.clamp(min(0.0, _side - _child.width * scale), 0.0))
      ..setEntry(1, 3, y.clamp(min(0.0, _side - _child.height * scale), 0.0));
  }

  double get _scale => _transform.value.entry(0, 0);
  double get _x => _transform.value.entry(0, 3);
  double get _y => _transform.value.entry(1, 3);

  /// Em volta do centro do quadrado.
  void _zoom(double factor) {
    final scale = (_scale * factor).clamp(1.0, _maxZoom);
    final ratio = scale / _scale;
    final center = _side / 2;
    _set(scale, center - (center - _x) * ratio, center - (center - _y) * ratio);
  }

  /// Um décimo do quadrado, na direção em que a foto é vista.
  void _move(int dx, int dy) =>
      _set(_scale, _x - dx * _side / 10, _y - dy * _side / 10);

  void _done() {
    int part(double value, double total) =>
        (value / total * cropUnit).round().clamp(0, cropUnit);
    Navigator.of(context).pop<PhotoCrop>((
      left: part(-_x / _scale, _child.width),
      top: part(-_y / _scale, _child.height),
      width: part(_side / _scale, _child.width),
      height: part(_side / _scale, _child.height),
    ));
  }

  Widget _button(String label, IconData icon, VoidCallback onPressed) =>
      IconButton(tooltip: label, icon: Icon(icon), onPressed: onPressed);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Fechar',
        icon: const Icon(AppIcons.close),
      ),
      title: const Text('Recortar'),
    ),
    body: Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = max(
                0.0,
                min(box.maxWidth, box.maxHeight) - AppSpacing.lg * 2,
              );
              if (side > 0) _layout(side);
              return Center(
                child: Container(
                  width: side,
                  height: side,
                  foregroundDecoration: BoxDecoration(
                    border: Border.all(color: context.colors.highlight),
                  ),
                  child: ClipRect(
                    child: InteractiveViewer(
                      transformationController: _transform,
                      constrained: false,
                      minScale: 1,
                      maxScale: _maxZoom,
                      child: SizedBox.fromSize(
                        size: _child,
                        child: Image.memory(
                          widget.photo.full,
                          fit: BoxFit.fill,
                          semanticLabel: 'Foto a recortar',
                          errorBuilder: (context, error, stack) =>
                              const Icon(AppIcons.noPhoto),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _button('Afastar', AppIcons.zoomOut, () => _zoom(1 / _zoomStep)),
            _button('Aproximar', AppIcons.zoomIn, () => _zoom(_zoomStep)),
            _button(
              'Ver mais à esquerda',
              AppIcons.moveLeft,
              () => _move(-1, 0),
            ),
            _button(
              'Ver mais à direita',
              AppIcons.moveRight,
              () => _move(1, 0),
            ),
            _button('Ver mais acima', AppIcons.moveUp, () => _move(0, -1)),
            _button('Ver mais abaixo', AppIcons.moveDown, () => _move(0, 1)),
          ],
        ),
        CfFooterActions(
          children: [CfButton(label: 'Usar recorte', onPressed: _done)],
        ),
      ],
    ),
  );
}
