import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/photo_model.dart';
import 'package:picflow_mobile/providers/feed_provider.dart';
import 'package:picflow_mobile/providers/photo_detail_provider.dart';
import 'package:picflow_mobile/services/api_exception.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

const _photo = PhotoModel(
  idPhoto: 'p1',
  idUser: 'someone-else',
  title: 'Moderation target',
  imageUrl: 'https://example.com/photo.jpg',
  thumbnailUrl: 'https://example.com/thumb.jpg',
  mediumUrl: 'https://example.com/medium.jpg',
  highResUrl: 'https://example.com/full.jpg',
);

class _ModerationPhotoService extends PhotoService {
  _ModerationPhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  int deleteCalls = 0;
  int getPhotosCalls = 0;
  bool fail = false;

  @override
  Future<List<PhotoModel>> getPhotos({
    String feed = 'explore',
    dynamic categoryId,
    String? userId,
    String? q,
    String? gear,
    String? sort,
  }) async {
    getPhotosCalls++;
    return const [_photo];
  }

  @override
  Future<PhotoModel> getPhotoDetail(dynamic photoId) async => _photo;

  @override
  Future<void> deletePhoto(dynamic photoId) async {
    deleteCalls++;
    if (fail) {
      throw ApiException(message: 'Not authorized to delete this photo', statusCode: 403);
    }
  }
}

void main() {
  test('admin photo deletion refreshes the feed and surfaces errors', () async {
    final service = _ModerationPhotoService();
    final container = ProviderContainer(
      overrides: [photoServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(feedProvider.notifier).fetchFeed();
    final notifier = container.read(photoDetailProvider('p1').notifier);
    await notifier.fetchDetail();
    final callsBeforeDelete = service.getPhotosCalls;

    expect(await notifier.deleteAsAdmin(), isTrue);
    expect(service.deleteCalls, 1);
    await container.read(feedProvider.notifier).fetchFeed();
    expect(service.getPhotosCalls, greaterThan(callsBeforeDelete));

    service.fail = true;
    expect(await notifier.deleteAsAdmin(), isFalse);
    expect(service.deleteCalls, 2);
    expect(
      container.read(photoDetailProvider('p1')).errorMessage,
      contains('Not authorized to delete this photo'),
    );
  });
}
