import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_colors.dart';
import '../utils/app_typography.dart';
import '../utils/constants.dart';

/// Tappable avatar that offers camera/gallery sources for profile pictures.
class AvatarPicker extends StatelessWidget {
  final String? avatarUrl;
  final ValueChanged<XFile> onPicked;

  AvatarPicker({
    super.key,
    this.avatarUrl,
    required this.onPicked,
  });

  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = avatarUrl == null || avatarUrl!.isEmpty
        ? ''
        : AppConstants.resolveImageUrl(avatarUrl);

    return GestureDetector(
      onTap: () => _showSourceSheet(context),
      child: Stack(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surfaceBorder, width: 1.5),
              image: resolvedUrl.isEmpty
                  ? null
                  : DecorationImage(
                      image: CachedNetworkImageProvider(resolvedUrl),
                      fit: BoxFit.cover,
                    ),
            ),
            child: resolvedUrl.isEmpty
                ? const Icon(
                    Icons.person_outline_rounded,
                    size: 36,
                    color: AppColors.textMuted,
                  )
                : null,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border:
                    Border.all(color: AppColors.canvas, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSourceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ganti Foto Profil', style: AppTypography.heading),
              const SizedBox(height: 8),
              Text(
                'Format JPG, PNG, WebP, GIF, atau TIFF dengan ukuran maksimal 25 MB.',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primary),
                title: Text('Ambil dari Kamera', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.pop(ctx);
                  _pick(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: Text('Pilih dari Galeri', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.pop(ctx);
                  _pick(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file != null) onPicked(file);
  }
}
