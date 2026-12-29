import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../domain/photo.dart';
import '../../domain/photo_cache.dart';
import 'product_thumbnail.dart';

const unreadablePhotoMessage =
    'Não foi possível ler esta imagem. Escolha outra ou tire uma foto.';

Future<PhotoOrigin?> showPhotoOrigin(BuildContext context) =>
    showCfActionSheet<PhotoOrigin>(
      context,
      title: 'Foto do produto',
      actions: const [
        CfAction(
          value: PhotoOrigin.camera,
          label: 'Tirar foto',
          icon: AppIcons.camera,
        ),
        CfAction(
          value: PhotoOrigin.gallery,
          label: 'Escolher da galeria',
          icon: AppIcons.gallery,
        ),
      ],
    );

/// `true` para escolher da galeria.
Future<bool> showCameraDenied(BuildContext context) => showCfConfirm(
  context,
  title: 'O aplicativo não tem acesso à câmera.',
  message: 'Libere nos Ajustes do aparelho ou escolha da galeria.',
  confirmLabel: 'Escolher da galeria',
  cancelLabel: 'Voltar',
);

/// A foto no alto do cadastro, com o que dá para fazer com ela.
class PhotoField extends StatelessWidget {
  const PhotoField({
    required this.photos,
    required this.photo,
    required this.preparing,
    required this.onChoose,
    required this.onRemove,
    this.onCrop,
    this.error,
    super.key,
  });

  final PhotoCache photos;
  final PhotoChange photo;
  final bool preparing;
  final String? error;
  final VoidCallback onChoose;
  final VoidCallback onRemove;

  /// Só a foto escolhida agora pode ser recortada.
  final VoidCallback? onCrop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final empty = photo is NoPhoto;
    final preview = switch (photo) {
      _ when preparing => const _Frame(
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Preparando a foto'),
        ),
      ),
      NoPhoto() => _Frame(
        child: Icon(
          AppIcons.camera,
          size: AppSizes.icon,
          color: c.textSecondary,
        ),
      ),
      NewPhoto(:final photo) => _Frame(
        child: Image.memory(
          photo.full,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          semanticLabel: 'Prévia da foto escolhida',
          errorBuilder: (context, error, stack) => const Icon(AppIcons.noPhoto),
        ),
      ),
      KeptPhoto(photoId: final id) || CopiedPhoto(sourceId: final id) =>
        ProductThumbnail(photos: photos, photoId: id, large: true),
    };
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CfButton(
          label: empty ? 'Adicionar foto' : 'Trocar foto',
          variant: CfButtonVariant.text,
          compact: true,
          onPressed: preparing ? null : onChoose,
        ),
        if (empty)
          Text(
            'Tire na hora ou escolha da galeria',
            style: AppText.support.copyWith(color: c.textSecondary),
          )
        else ...[
          if (onCrop != null)
            CfButton(
              label: 'Recortar',
              variant: CfButtonVariant.text,
              compact: true,
              onPressed: preparing ? null : onCrop,
            ),
          CfButton(
            label: 'Remover',
            variant: CfButtonVariant.text,
            compact: true,
            onPressed: preparing ? null : onRemove,
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (isLargeText(context))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [preview, actions],
          )
        else
          Row(
            spacing: AppSpacing.lg,
            children: [
              preview,
              Expanded(child: actions),
            ],
          ),
        if (error != null) CfNote(kind: CfNoteKind.error, message: error!),
      ],
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.photo,
    height: AppSizes.photo,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadius.medium,
      border: Border.all(color: context.colors.border),
    ),
    child: child,
  );
}
