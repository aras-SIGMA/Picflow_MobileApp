import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/photo_model.dart';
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
  likesCount: 2,
);

class _CountingPhotoService extends PhotoService {
  _CountingPhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  int toggleLikeCalls = 0;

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
  Future<Map<String, dynamic>> toggleLike(dynamic photoId) async {
    toggleLikeCalls++;
    return {'is_liked': true, 'likes_count': 3};
  }
}

void main() {
  test('photo detail like sends one request and syncs the feed', () async {
    final service = _CountingPhotoService();
    final container = ProviderContainer(
      overrides: [photoServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(feedProvider.notifier).fetchFeed();
    final notifier = container.read(photoDetailProvider('p1').notifier);
    await notifier.fetchDetail();

    await notifier.toggleLike();

    expect(service.toggleLikeCalls, 1);
    expect(container.read(feedProvider).photos.single.isLiked, isTrue);
    expect(container.read(feedProvider).photos.single.likesCount, 3);
    expect(container.read(photoDetailProvider('p1')).photo!.isLiked, isTrue);
  });
}
