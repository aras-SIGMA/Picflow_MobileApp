import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment_model.dart';
import '../providers/auth_provider.dart';
import '../providers/comments_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_typography.dart';

class CommentSection extends ConsumerStatefulWidget {
  final dynamic photoId;
  final bool isPhotoOwner;

  const CommentSection({
    super.key,
    required this.photoId,
    this.isPhotoOwner = false,
  });

  @override
  ConsumerState<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends ConsumerState<CommentSection> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await ref
        .read(commentsProvider(widget.photoId).notifier)
        .addComment(_controller.text);
    if (!mounted) return;

    if (success) {
      _controller.clear();
      FocusScope.of(context).unfocus();
    } else {
      final message = ref.read(commentsProvider(widget.photoId)).errorMessage;
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _confirmDelete(CommentModel comment) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus Komentar', style: AppTypography.subheading),
        content: Text(
          'Hapus komentar ini? Tindakan ini tidak dapat dibatalkan.',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(commentsProvider(widget.photoId).notifier)
        .deleteComment(comment.idComment);
    if (!mounted) return;

    if (!success) {
      final message = ref.read(commentsProvider(widget.photoId)).errorMessage;
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Widget _buildAvatar(CommentModel comment) {
    final url = comment.user?.avatarUrl;
    return CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.surfaceSubtle,
      backgroundImage: url != null && url.isNotEmpty
          ? CachedNetworkImageProvider(url)
          : null,
      child: url == null || url.isEmpty
          ? Text(
              (comment.user?.username ?? '?').substring(0, 1).toUpperCase(),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }

  Widget _buildComment(CommentModel comment, {required bool isAdmin}) {
    final canDelete = comment.isOwner || widget.isPhotoOwner || isAdmin;
    final isModeration =
        isAdmin && !comment.isOwner && !widget.isPhotoOwner;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatar(comment),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        comment.user?.username ?? 'Creator',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (comment.createdAt != null)
                      Text(
                        comment.createdAt!.split('T').first,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textFaint,
                        ),
                      ),
                    if (canDelete)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppColors.textFaint,
                        ),
                        tooltip: isModeration
                            ? 'Hapus sebagai admin'
                            : 'Hapus komentar',
                        onPressed: () => _confirmDelete(comment),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  comment.content,
                  style: AppTypography.bodyRegular.copyWith(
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

  @override
  Widget build(BuildContext context) {
    final commentsState = ref.watch(commentsProvider(widget.photoId));
    final authState = ref.watch(authProvider);
    final isAuthenticated = authState.isAuthenticated;
    final isAdmin = authState.user?.isAdmin == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Komentar (${commentsState.comments.length})',
                style: AppTypography.subheading.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (commentsState.isLoading && commentsState.comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ),
            )
          else if (commentsState.comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Belum ada komentar. Jadi yang pertama!',
                style: AppTypography.bodyRegular.copyWith(
                  color: AppColors.textFaint,
                ),
              ),
            )
          else
            ...commentsState.comments.map(
              (comment) => _buildComment(comment, isAdmin: isAdmin),
            ),
          if (commentsState.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                commentsState.errorMessage!,
                style: AppTypography.caption.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 4),
          if (isAuthenticated)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !commentsState.isSubmitting,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      hintText: 'Tulis komentar...',
                      hintStyle: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textFaint,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.surfaceBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.surfaceBorder,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    style: AppTypography.bodyRegular,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) =>
                        commentsState.isSubmitting ? null : _submit(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: commentsState.isSubmitting ? null : _submit,
                  icon: commentsState.isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.textFaint,
                  ),
                ),
              ],
            )
          else
            Text(
              'Masuk untuk menambahkan komentar.',
              style: AppTypography.caption.copyWith(color: AppColors.textFaint),
            ),
        ],
      ),
    );
  }
}
