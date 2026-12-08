import 'photo_model.dart';
import 'user_model.dart';

class CreatorStats {
  final int photosCount;
  final int followersCount;
  final int followingCount;
  final int totalLikes;

  const CreatorStats({
    this.photosCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.totalLikes = 0,
  });

  factory CreatorStats.fromJson(Map<String, dynamic> json) {
    int read(String key) => int.tryParse(json[key]?.toString() ?? '0') ?? 0;

    return CreatorStats(
      photosCount: read('photos_count'),
      followersCount: read('followers_count'),
      followingCount: read('following_count'),
      totalLikes: read('total_likes'),
    );
  }

  CreatorStats copyWith({
    int? photosCount,
    int? followersCount,
    int? followingCount,
    int? totalLikes,
  }) {
    return CreatorStats(
      photosCount: photosCount ?? this.photosCount,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      totalLikes: totalLikes ?? this.totalLikes,
    );
  }
}

class CreatorProfileModel {
  final UserModel profile;
  final CreatorStats stats;
  final bool isFollowing;
  final bool isSelf;
  final List<PhotoModel> photos;

  const CreatorProfileModel({
    required this.profile,
    required this.stats,
    required this.isFollowing,
    required this.isSelf,
    this.photos = const [],
  });

  factory CreatorProfileModel.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profile'] as Map<String, dynamic>? ?? {};
    final rawStats = json['stats'] as Map<String, dynamic>? ?? {};
    final rawPhotos = json['photos'] as List<dynamic>? ?? [];

    return CreatorProfileModel(
      profile: UserModel.fromJson(rawProfile),
      stats: CreatorStats.fromJson(rawStats),
      isFollowing: json['is_following'] as bool? ?? false,
      isSelf: json['is_self'] as bool? ?? false,
      photos: rawPhotos
          .map((item) => PhotoModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  CreatorProfileModel copyWith({
    UserModel? profile,
    CreatorStats? stats,
    bool? isFollowing,
    bool? isSelf,
    List<PhotoModel>? photos,
  }) {
    return CreatorProfileModel(
      profile: profile ?? this.profile,
      stats: stats ?? this.stats,
      isFollowing: isFollowing ?? this.isFollowing,
      isSelf: isSelf ?? this.isSelf,
      photos: photos ?? this.photos,
    );
  }
}
