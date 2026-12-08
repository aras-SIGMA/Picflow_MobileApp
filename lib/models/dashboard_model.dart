import 'user_model.dart';

double _readDouble(dynamic value) =>
    double.tryParse(value?.toString() ?? '0') ?? 0;

int _readInt(dynamic value) => int.tryParse(value?.toString() ?? '0') ?? 0;

class DashboardSummary {
  final int totalPosts;
  final int totalLikes;
  final int totalComments;
  final int followersCount;
  final int followingCount;
  final int totalCritiques;
  final double overallCritiqueScore;

  const DashboardSummary({
    this.totalPosts = 0,
    this.totalLikes = 0,
    this.totalComments = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.totalCritiques = 0,
    this.overallCritiqueScore = 0,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalPosts: _readInt(json['total_posts']),
      totalLikes: _readInt(json['total_likes']),
      totalComments: _readInt(json['total_comments']),
      followersCount: _readInt(json['followers_count']),
      followingCount: _readInt(json['following_count']),
      totalCritiques: _readInt(json['total_critiques']),
      overallCritiqueScore: _readDouble(json['overall_critique_score']),
    );
  }
}

class CritiquePillars {
  final double composition;
  final double lighting;
  final double color;
  final double concept;
  final int totalReviews;

  const CritiquePillars({
    this.composition = 0,
    this.lighting = 0,
    this.color = 0,
    this.concept = 0,
    this.totalReviews = 0,
  });

  factory CritiquePillars.fromJson(Map<String, dynamic> json) {
    return CritiquePillars(
      composition: _readDouble(json['composition']),
      lighting: _readDouble(json['lighting']),
      color: _readDouble(json['color']),
      concept: _readDouble(json['concept']),
      totalReviews: _readInt(json['total_reviews']),
    );
  }
}

class DashboardTopPhoto {
  final String idPhoto;
  final String title;
  final String imageUrl;
  final int likesCount;
  final int commentsCount;
  final String? createdAt;

  const DashboardTopPhoto({
    required this.idPhoto,
    required this.title,
    required this.imageUrl,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.createdAt,
  });

  factory DashboardTopPhoto.fromJson(Map<String, dynamic> json) {
    return DashboardTopPhoto(
      idPhoto: (json['id_photo'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      likesCount: _readInt(json['likes_count']),
      commentsCount: _readInt(json['comments_count']),
      createdAt: json['created_at'] as String?,
    );
  }
}

class RecentCritique {
  final String idCritique;
  final double overallScore;
  final String? strengths;
  final String? improvements;
  final String? createdAt;
  final String reviewerName;
  final String? reviewerAvatar;

  const RecentCritique({
    required this.idCritique,
    required this.overallScore,
    this.strengths,
    this.improvements,
    this.createdAt,
    this.reviewerName = 'Reviewer',
    this.reviewerAvatar,
  });

  factory RecentCritique.fromJson(Map<String, dynamic> json) {
    final reviewer = json['reviewer'] as Map<String, dynamic>? ?? {};
    return RecentCritique(
      idCritique: (json['id_critique'] ?? '').toString(),
      overallScore: _readDouble(json['overall_score']),
      strengths: json['strengths'] as String?,
      improvements: json['improvements'] as String?,
      createdAt: json['created_at'] as String?,
      reviewerName: (reviewer['username'] ?? 'Reviewer').toString(),
      reviewerAvatar: reviewer['avatar_url'] as String?,
    );
  }
}

class DashboardTimelineEntry {
  final String date;
  final int likes;
  final int followers;
  final int comments;
  final int critiques;
  final int posts;
  final int totalEngagement;

  const DashboardTimelineEntry({
    required this.date,
    this.likes = 0,
    this.followers = 0,
    this.comments = 0,
    this.critiques = 0,
    this.posts = 0,
    this.totalEngagement = 0,
  });

  factory DashboardTimelineEntry.fromJson(Map<String, dynamic> json) {
    return DashboardTimelineEntry(
      date: (json['date'] ?? '').toString(),
      likes: _readInt(json['likes']),
      followers: _readInt(json['followers']),
      comments: _readInt(json['comments']),
      critiques: _readInt(json['critiques']),
      posts: _readInt(json['posts']),
      totalEngagement: _readInt(json['total_engagement']),
    );
  }
}

class DashboardModel {
  final UserModel? profile;
  final String period;
  final DashboardSummary summary;
  final CritiquePillars critiquePillars;
  final List<DashboardTopPhoto> topPhotos;
  final List<RecentCritique> recentCritiques;
  final List<DashboardTimelineEntry> timeline;

  const DashboardModel({
    this.profile,
    this.period = '30d',
    this.summary = const DashboardSummary(),
    this.critiquePillars = const CritiquePillars(),
    this.topPhotos = const [],
    this.recentCritiques = const [],
    this.timeline = const [],
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profile'] as Map<String, dynamic>?;
    final rawSummary = json['summary'] as Map<String, dynamic>? ?? {};
    final rawPillars = json['critique_pillars'] as Map<String, dynamic>? ?? {};
    final rawTopPhotos = json['top_photos'] as List<dynamic>? ?? [];
    final rawCritiques = json['recent_critiques'] as List<dynamic>? ?? [];
    final rawTimeline = json['timeline'] as List<dynamic>? ?? [];

    return DashboardModel(
      profile: rawProfile == null ? null : UserModel.fromJson(rawProfile),
      period: (json['period'] ?? '30d').toString(),
      summary: DashboardSummary.fromJson(rawSummary),
      critiquePillars: CritiquePillars.fromJson(rawPillars),
      topPhotos: rawTopPhotos
          .map((item) => DashboardTopPhoto.fromJson(item as Map<String, dynamic>))
          .toList(),
      recentCritiques: rawCritiques
          .map((item) => RecentCritique.fromJson(item as Map<String, dynamic>))
          .toList(),
      timeline: rawTimeline
          .map(
            (item) =>
                DashboardTimelineEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
