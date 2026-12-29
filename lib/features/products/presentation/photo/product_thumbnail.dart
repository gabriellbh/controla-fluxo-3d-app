import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../domain/photo.dart';
import '../../domain/photo_cache.dart';

/// A foto do produto. Sem ela, ou se não carregar, o ícone neutro.
class ProductThumbnail extends StatefulWidget {
  const ProductThumbnail({
    required this.photos,
    required this.photoId,
    this.large = false,
    super.key,
  });

  final PhotoCache photos;
  final String? photoId;

  /// No alto do detalhe, com a foto inteira.
  final bool large;

  @override
  State<ProductThumbnail> createState() => _ProductThumbnailState();
}

class _ProductThumbnailState extends State<ProductThumbnail> {
  Future<Uint8List>? _bytes;

  PhotoSize get _photoSize => widget.large ? PhotoSize.full : PhotoSize.thumb;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(ProductThumbnail old) {
    super.didUpdateWidget(old);
    if (old.photoId != widget.photoId) _read();
  }

  void _read() {
    final id = widget.photoId;
    _bytes = id == null ? null : widget.photos.get(id, _photoSize);
    // A falha vira o ícone, na construção.
    _bytes?.ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = widget.large ? AppSizes.photo : AppSizes.thumbnail;
    final empty = Icon(
      AppIcons.noPhoto,
      size: AppSizes.icon,
      color: c.textSecondary,
    );
    final id = widget.photoId;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadius.medium,
          border: Border.all(color: c.border),
        ),
        child: id == null
            ? empty
            : FutureBuilder(
                key: ValueKey(id),
                future: _bytes,
                initialData: widget.photos.peek(id, _photoSize),
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  if (bytes == null) return empty;
                  return Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    // Decodifica no tamanho em que aparece.
                    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    errorBuilder: (context, error, stack) => empty,
                  );
                },
              ),
      ),
    );
  }
}
