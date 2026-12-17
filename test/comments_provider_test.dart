import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/comment_model.dart';
import 'package:picflow_mobile/models/photo_model.dart';
import 'package:picflow_mobile/providers/comments_provider.dart';
import 'package:picflow_mobile/providers/feed_provider.dart';
import 'package:picflow_mobile/providers/photo_detail_provider.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

const _photo = PhotoModel(
  idPhoto: 'p1',
  idUser: 'u1',
  title: 'Test photo',
  imageUrl: 'https://example.com/photo.jpg',
  thumbnailUrl: 'https://example.com/thumb.jpg',
  mediumUrl: 'https://example.com/medium.jpg',
  highResUrl: 'https://example.com/full.jpg',
);

class _CommentsPhotoService extends PhotoService {
  _CommentsPhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  final List<CommentModel> stored = [];
  int addCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<PhotoModel>> getPhotos({
    String feed = 'explore',
    dynamic categoryId,
    String? userId,
    String? q,
    String? gear,
    String? sort,
  }) async => const [_photo];

  @override
  Future<PhotoModel> getPhotoDetail(dynamic photoId) async => _photo;

  @override
  Future<List<CommentModel>> getComments(dynamic photoId) async =>
      List.unmodifiable(stored);

  @override
  Future<Map<String, dynamic>> addComment(
    dynamic photoId,
    String content,
  ) async {
    addCalls++;
    final comment = CommentModel(
      idComment: 'c1',
      idPhoto: photoId.toString(),
      idUser: 'u2',
      content: content,
      isOwner: true,
      user: const CommentUser(idUser: 'u2', username: 'viewer'),
    );
    stored.add(comment);
    return {'comment': comment, 'comments_count': stored.length};
  }

  @override
  Future<int> deleteComment(dynamic photoId, dynamic commentId) async {
    deleteCalls++;
    stored.removeWhere((comment) => comment.idComment == commentId);
    return stored.length;
  }
}

void main() {
  test('comment add/delete updates detail and feed counts', () async {
    final service = _CommentsPhotoService();
    final container = ProviderContainer(
      overrides: [photoServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(feedProvider.notifier).fetchFeed();
    await container.read(photoDetailProvider('p1').notifier).fetchDetail();
    final notifier = container.read(commentsProvider('p1').notifier);

    final added = await notifier.addComment('  Karya bagus!  ');

    expect(added, isTrue);
    expect(service.addCalls, 1);
    expect(service.stored.single.content, 'Karya bagus!');
    expect(container.read(commentsProvider('p1')).comments, hasLength(1));
    expect(
      container.read(photoDetailProvider('p1')).photo!.commentsCount,
      1,
    );
    expect(container.read(feedProvider).photos.single.commentsCount, 1);

    final deleted = await notifier.deleteComment('c1');

    expect(deleted, isTrue);
    expect(service.deleteCalls, 1);
    expect(container.read(commentsProvider('p1')).comments, isEmpty);
    expect(
      container.read(photoDetailProvider('p1')).photo!.commentsCount,
      0,
    );
    expect(container.read(feedProvider).photos.single.commentsCount, 0);
  });
}
