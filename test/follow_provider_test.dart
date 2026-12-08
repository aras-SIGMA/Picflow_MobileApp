import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/creator_profile_model.dart';
import 'package:picflow_mobile/models/user_model.dart';
import 'package:picflow_mobile/providers/creator_profile_provider.dart';
import 'package:picflow_mobile/providers/feed_provider.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';
import 'package:picflow_mobile/services/user_service.dart';

class _FakeUserService extends UserService {
  _FakeUserService()
    : super(apiService: ApiService(storageService: StorageService()));

  bool _following = false;
  int toggleCalls = 0;

  @override
  Future<CreatorProfileModel> getPublicProfile(String idOrUsername) async {
    return CreatorProfileModel(
      profile: UserModel(
        idUser: idOrUsername,
        username: 'beta',
        email: '',
        role: 'user',
      ),
      stats: CreatorStats(photosCount: 3, followersCount: 10),
      isFollowing: _following,
      isSelf: false,
    );
  }

  @override
  Future<Map<String, dynamic>> toggleFollow(String id) async {
    toggleCalls++;
    _following = !_following;
    return {
      'is_following': _following,
      'followers_count': _following ? 11 : 10,
    };
  }
}

class _NoopFeedNotifier extends StateNotifier<FeedState>
    implements FeedNotifier {
  _NoopFeedNotifier() : super(const FeedState());

  @override
  Future<void> fetchFeed({bool isRefresh = false}) async {}

  @override
  void selectCategory(dynamic categoryId) {}

  @override
  void setFeedTab(String tab) {}

  @override
  Future<void> toggleLike(dynamic photoId) async {}

  @override
  void syncLike(
    dynamic photoId, {
    required bool isLiked,
    required int likesCount,
  }) {}

  @override
  void syncCommentsCount(dynamic photoId, {required int count}) {}
}

void main() {
  test('follow toggle updates state and follower count', () async {
    final service = _FakeUserService();
    final container = ProviderContainer(
      overrides: [
        userServiceProvider.overrideWithValue(service),
        feedProvider.overrideWith((ref) => _NoopFeedNotifier()),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(creatorProfileProvider('u2').notifier);
    await notifier.fetchProfile();

    expect(container.read(creatorProfileProvider('u2')).profile!.isFollowing, isFalse);
    expect(
      container.read(creatorProfileProvider('u2')).profile!.stats.followersCount,
      10,
    );

    await notifier.toggleFollow();
    expect(service.toggleCalls, 1);
    expect(container.read(creatorProfileProvider('u2')).profile!.isFollowing, isTrue);
    expect(
      container.read(creatorProfileProvider('u2')).profile!.stats.followersCount,
      11,
    );

    await notifier.toggleFollow();
    expect(service.toggleCalls, 2);
    expect(container.read(creatorProfileProvider('u2')).profile!.isFollowing, isFalse);
    expect(
      container.read(creatorProfileProvider('u2')).profile!.stats.followersCount,
      10,
    );
  });
}
