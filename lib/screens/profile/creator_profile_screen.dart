import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../providers/creator_profile_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_typography.dart';
import '../../utils/constants.dart';
import '../photo_detail/photo_detail_screen.dart';

class CreatorProfileScreen extends ConsumerWidget {
  final String identifier;

  const CreatorProfileScreen({super.key, required this.identifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(creatorProfileProvider(identifier));
    final isAuthenticated = ref.watch(authProvider).isAuthenticated;

    ref.listen<CreatorProfileState>(creatorProfileProvider(identifier), (
      previous,
      next,
    ) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.profile?.profile.username ?? 'Profil Kreator',
          style: AppTypography.subheading.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: _buildBody(context, ref, state, isAuthenticated),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    CreatorProfileState state,
    bool isAuthenticated,
  ) {
    if (state.isLoading && state.profile == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      );
    }

    if (state.errorMessage != null && state.profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.errorMessage!,
                textAlign: TextAlign.center,
                style: AppTypography.bodyRegular,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(creatorProfileProvider(identifier).notifier)
                        .fetchProfile(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final profile = state.profile;
    if (profile == null) {
      return const Center(child: Text('Profil kreator tidak tersedia.'));
    }

    final avatarUrl = AppConstants.resolveImageUrl(
      profile.profile.profilePictureUrl,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surfaceBorder, width: 1.5),
                  image: avatarUrl.isNotEmpty
                      ? DecorationImage(
                          image: CachedNetworkImageProvider(avatarUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: avatarUrl.isEmpty
                    ? const Icon(
                        Icons.person_outline_rounded,
                        size: 36,
                        color: AppColors.textMuted,
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.profile.fullName?.trim().isNotEmpty == true
                          ? profile.profile.fullName!
                          : profile.profile.username,
                      style: AppTypography.heading.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${profile.profile.username}',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (profile.profile.role == 'admin')
                      const SizedBox(height: 4),
                    if (profile.profile.role == 'admin')
                      Text(
                        'Admin PicFlow',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.profile.bio?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 14),
            Text(
              profile.profile.bio!,
              style: AppTypography.bodyRegular.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              _StatTile(label: 'Karya', value: profile.stats.photosCount),
              _StatTile(label: 'Pengikut', value: profile.stats.followersCount),
              _StatTile(label: 'Mengikuti', value: profile.stats.followingCount),
              _StatTile(label: 'Likes', value: profile.stats.totalLikes),
            ],
          ),
          const SizedBox(height: 18),
          if (profile.isSelf)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Ini profil Anda',
                style: AppTypography.caption.copyWith(color: AppColors.textMuted),
              ),
            )
          else if (isAuthenticated)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: state.isActionLoading
                    ? null
                    : () => ref
                          .read(creatorProfileProvider(identifier).notifier)
                          .toggleFollow(),
                icon: Icon(
                  profile.isFollowing
                      ? Icons.check_rounded
                      : Icons.person_add_alt_1_rounded,
                  size: 18,
                ),
                label: Text(
                  profile.isFollowing ? 'Mengikuti' : 'Ikuti Kreator',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: profile.isFollowing
                      ? AppColors.surfaceSubtle
                      : AppColors.primary,
                  foregroundColor: profile.isFollowing
                      ? AppColors.textMain
                      : Colors.white,
                  side: profile.isFollowing
                      ? const BorderSide(color: AppColors.surfaceBorder)
                      : BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            )
          else
            Text(
              'Masuk untuk mengikuti kreator ini.',
              style: AppTypography.caption.copyWith(color: AppColors.textFaint),
            ),
          const SizedBox(height: 24),
          Text(
            'Portofolio (${profile.photos.length})',
            style: AppTypography.subheading.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (profile.photos.isEmpty)
            Text(
              'Belum ada karya yang dipublikasikan.',
              style: AppTypography.bodyRegular.copyWith(
                color: AppColors.textFaint,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemCount: profile.photos.length,
              itemBuilder: (context, index) {
                final photo = profile.photos[index];
                final url = AppConstants.resolveImageUrl(
                  photo.thumbnailUrl.isNotEmpty
                      ? photo.thumbnailUrl
                      : photo.imageUrl,
                );
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PhotoDetailScreen(
                          photoId: photo.idPhoto,
                          initialPhoto: photo,
                        ),
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      placeholder: (context, _) => Container(
                        color: AppColors.imagePlaceholder,
                      ),
                      errorWidget: (context, _, _) => Container(
                        color: AppColors.imagePlaceholder,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: AppTypography.subheading.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
