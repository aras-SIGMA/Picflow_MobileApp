import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/creator_profile_model.dart';
import '../services/api_exception.dart';
import '../services/user_service.dart';
import 'feed_provider.dart';

class CreatorProfileState {
  final CreatorProfileModel? profile;
  final bool isLoading;
  final bool isActionLoading;
  final String? errorMessage;

  const CreatorProfileState({
    this.profile,
    this.isLoading = false,
    this.isActionLoading = false,
    this.errorMessage,
  });

  CreatorProfileState copyWith({
    CreatorProfileModel? profile,
    bool? isLoading,
    bool? isActionLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CreatorProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final creatorProfileProvider = StateNotifierProvider.family
    .autoDispose<CreatorProfileNotifier, CreatorProfileState, String>((
  ref,
  identifier,
) {
  final userService = ref.watch(userServiceProvider);
  return CreatorProfileNotifier(
    userService: userService,
    identifier: identifier,
    ref: ref,
  );
});

class CreatorProfileNotifier extends StateNotifier<CreatorProfileState> {
  final UserService userService;
  final String identifier;
  final Ref ref;

  CreatorProfileNotifier({
    required this.userService,
    required this.identifier,
    required this.ref,
  }) : super(const CreatorProfileState()) {
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await userService.getPublicProfile(identifier);
      state = state.copyWith(
        profile: profile,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat profil kreator. Silakan coba lagi.',
      );
    }
  }

  Future<void> toggleFollow() async {
    final current = state.profile;
    if (current == null || current.isSelf || state.isActionLoading) return;

    final previousFollowing = current.isFollowing;
    final previousFollowers = current.stats.followersCount;

    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      profile: current.copyWith(
        isFollowing: !previousFollowing,
        stats: current.stats.copyWith(
          followersCount: previousFollowing
              ? (previousFollowers > 0 ? previousFollowers - 1 : 0)
              : previousFollowers + 1,
        ),
      ),
    );

    try {
      final result = await userService.toggleFollow(current.profile.idUser);
      final isFollowing = result['is_following'] as bool;
      final followersCount = result['followers_count'] as int;

      state = state.copyWith(
        isActionLoading: false,
        profile: state.profile!.copyWith(
          isFollowing: isFollowing,
          stats: state.profile!.stats.copyWith(
            followersCount: followersCount,
          ),
        ),
      );
      ref.invalidate(feedProvider);
    } on ApiException catch (e) {
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: e.toString(),
        profile: current,
      );
    } catch (_) {
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Gagal mengubah status follow. Silakan coba lagi.',
        profile: current,
      );
    }
  }
}
