import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_notification.dart';
import '../../providers/notifications_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_typography.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Aktivitas Langsung',
          style: AppTypography.subheading.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
              child: const Text('Tandai dibaca'),
            ),
          IconButton(
            tooltip: 'Hapus riwayat',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: state.items.isEmpty
                ? null
                : () => ref.read(notificationsProvider.notifier).clear(),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatusBanner(state),
          Expanded(
            child: state.items.isEmpty
                ? _buildEmptyState(state)
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: state.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _buildItem(state.items[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(NotificationsState state) {
    if (state.status == NotificationsStatus.connecting) {
      return _banner(
        icon: Icons.sync_rounded,
        color: AppColors.textMuted,
        text: 'Menghubungkan ke aliran aktivitas...',
      );
    }
    if (state.status == NotificationsStatus.error) {
      return _banner(
        icon: Icons.cloud_off_rounded,
        color: AppColors.danger,
        text: state.errorMessage ?? 'Koneksi notifikasi terputus.',
      );
    }
    if (state.status == NotificationsStatus.connected) {
      return _banner(
        icon: Icons.bolt_rounded,
        color: AppColors.success,
        text: 'Terhubung · aktivitas baru muncul otomatis',
      );
    }
    return const SizedBox.shrink();
  }

  Widget _banner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.surfaceSubtle,
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(NotificationsState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 48,
              color: AppColors.textFaint,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada aktivitas',
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              state.status == NotificationsStatus.error
                  ? 'Periksa koneksi, lalu buka kembali halaman ini.'
                  : 'Suka, komentar, kritik, dan pengikut baru akan muncul di sini saat Anda online.',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(AppNotification item) {
    final color = _colorFor(item.kind);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: item.isRead
            ? AppColors.surfaceElevated
            : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(_iconFor(item.kind), size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: item.isRead
                              ? FontWeight.w600
                              : FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                    Text(
                      _timeLabel(item.timestamp),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.body,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(NotificationKind kind) => switch (kind) {
    NotificationKind.like => Icons.favorite_outline_rounded,
    NotificationKind.commentAdded ||
    NotificationKind.commentDeleted =>
      Icons.chat_bubble_outline_rounded,
    NotificationKind.critiqueAdded ||
    NotificationKind.critiqueUpdated ||
    NotificationKind.critiqueDeleted =>
      Icons.rate_review_outlined,
    NotificationKind.follow => Icons.person_add_alt_1_outlined,
    NotificationKind.photoDeleted => Icons.photo_album_outlined,
    NotificationKind.unknown => Icons.notifications_none_rounded,
  };

  Color _colorFor(NotificationKind kind) => switch (kind) {
    NotificationKind.like => AppColors.danger,
    NotificationKind.commentAdded ||
    NotificationKind.commentDeleted => AppColors.primary,
    NotificationKind.critiqueAdded ||
    NotificationKind.critiqueUpdated ||
    NotificationKind.critiqueDeleted => AppColors.warning,
    NotificationKind.follow => AppColors.success,
    NotificationKind.photoDeleted => AppColors.textMuted,
    NotificationKind.unknown => AppColors.textFaint,
  };

  String _timeLabel(DateTime time) {
    final difference = DateTime.now().difference(time);
    if (difference.inMinutes < 1) return 'baru saja';
    if (difference.inMinutes < 60) return '${difference.inMinutes} mnt';
    if (difference.inHours < 24) return '${difference.inHours} jam';
    return '${difference.inDays} hr';
  }
}
