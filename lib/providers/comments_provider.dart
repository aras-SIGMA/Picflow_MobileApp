import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment_model.dart';
import '../services/api_exception.dart';
import '../services/photo_service.dart';
import 'feed_provider.dart';
import 'photo_detail_provider.dart';

class CommentsState {
  final List<CommentModel> comments;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  const CommentsState({
    this.comments = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  CommentsState copyWith({
    List<CommentModel>? comments,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CommentsState(
      comments: comments ?? this.comments,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final commentsProvider = StateNotifierProvider.family
    .autoDispose<CommentsNotifier, CommentsState, dynamic>((
  ref,
  photoId,
) {
  final photoService = ref.watch(photoServiceProvider);
  return CommentsNotifier(
    photoService: photoService,
    photoId: photoId,
    ref: ref,
  );
});

class CommentsNotifier extends StateNotifier<CommentsState> {
  final PhotoService photoService;
  final dynamic photoId;
  final Ref ref;

  CommentsNotifier({
    required this.photoService,
    required this.photoId,
    required this.ref,
  }) : super(const CommentsState()) {
    fetchComments();
  }

  Future<void> fetchComments() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final comments = await photoService.getComments(photoId);
      state = state.copyWith(
        comments: comments,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat komentar. Silakan coba lagi.',
      );
    }
  }

  Future<bool> addComment(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(errorMessage: 'Komentar tidak boleh kosong.');
      return false;
    }
    if (trimmed.length > 1000) {
      state = state.copyWith(
        errorMessage: 'Komentar tidak boleh lebih dari 1000 karakter.',
      );
      return false;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await photoService.addComment(photoId, trimmed);
      final comment = result['comment'] as CommentModel;
      final count = result['comments_count'] as int;

      state = state.copyWith(
        comments: [...state.comments, comment],
        isSubmitting: false,
        clearError: true,
      );
      _syncCount(count);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal mengirim komentar. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> deleteComment(String commentId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final count = await photoService.deleteComment(photoId, commentId);
      state = state.copyWith(
        comments: state.comments
            .where((comment) => comment.idComment != commentId)
            .toList(),
        isSubmitting: false,
        clearError: true,
      );
      _syncCount(count);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menghapus komentar. Silakan coba lagi.',
      );
      return false;
    }
  }

  void _syncCount(int count) {
    ref.read(photoDetailProvider(photoId).notifier).updateCommentsCount(count);
    ref.read(feedProvider.notifier).syncCommentsCount(photoId, count: count);
  }
}
