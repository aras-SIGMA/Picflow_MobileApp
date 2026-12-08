enum NotificationKind {
  like,
  commentAdded,
  commentDeleted,
  critiqueAdded,
  critiqueUpdated,
  critiqueDeleted,
  follow,
  photoDeleted,
  unknown,
}

/// A single activity event received from the backend SSE stream.
///
/// The backend broadcasts platform-wide activity and does not persist
/// notifications, so these live in memory for the current session only.
class AppNotification {
  final String id;
  final String event;
  final NotificationKind kind;
  final String targetId;
  final String actorId;
  final String actorName;
  final String? avatarUrl;
  final String? content;
  final double? score;
  final bool? isLiked;
  final int? likesCount;
  final int? commentsCount;
  final int? followersCount;
  final DateTime timestamp;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.event,
    required this.kind,
    required this.targetId,
    this.actorId = '',
    this.actorName = 'Seseorang',
    this.avatarUrl,
    this.content,
    this.score,
    this.isLiked,
    this.likesCount,
    this.commentsCount,
    this.followersCount,
    required this.timestamp,
    this.isRead = false,
  });

  factory AppNotification.fromEvent(String event, Map<String, dynamic> payload) {
    Map<String, dynamic>? asMap(dynamic value) =>
        value is Map<String, dynamic> ? value : null;
    int? asInt(dynamic value) => int.tryParse(value?.toString() ?? '');
    double? asDouble(dynamic value) => double.tryParse(value?.toString() ?? '');

    final comment = asMap(payload['comment']);
    final critique = asMap(payload['critique']);
    final nestedUser = asMap(comment?['user']) ?? asMap(critique?['user']);

    final actorId = (payload['user_id'] ??
            payload['follower_id'] ??
            comment?['id_user'] ??
            critique?['id_user'])
        ?.toString();
    final targetId =
        (payload['photo_id'] ?? payload['creator_id'])?.toString() ?? '';
    final rawTimestamp = payload['timestamp'];

    return AppNotification(
      id: [
        event,
        rawTimestamp?.toString() ?? '0',
        targetId,
        actorId ?? '',
        comment?['id_comment'] ?? critique?['id_critique'] ?? '',
      ].join(':'),
      event: event,
      kind: _kindFor(event),
      targetId: targetId,
      actorId: actorId ?? '',
      actorName: (nestedUser?['username'] ?? 'Seseorang').toString(),
      avatarUrl: nestedUser?['avatar_url'] as String?,
      content: (comment?['content'] ?? critique?['strengths'])?.toString(),
      score: asDouble(critique?['overall_score']),
      isLiked: payload['is_liked'] is bool ? payload['is_liked'] as bool : null,
      likesCount: asInt(payload['likes_count']),
      commentsCount: asInt(payload['comments_count']),
      followersCount: asInt(payload['followers_count']),
      timestamp: rawTimestamp is num
          ? DateTime.fromMillisecondsSinceEpoch(rawTimestamp.toInt())
          : DateTime.tryParse(rawTimestamp?.toString() ?? '') ?? DateTime.now(),
    );
  }

  static NotificationKind _kindFor(String event) => switch (event) {
    'photo:liked' => NotificationKind.like,
    'comment:added' => NotificationKind.commentAdded,
    'comment:deleted' => NotificationKind.commentDeleted,
    'critique:added' => NotificationKind.critiqueAdded,
    'critique:updated' => NotificationKind.critiqueUpdated,
    'critique:deleted' => NotificationKind.critiqueDeleted,
    'creator:followed' => NotificationKind.follow,
    'photo:deleted' => NotificationKind.photoDeleted,
    _ => NotificationKind.unknown,
  };

  String get title => switch (kind) {
    NotificationKind.like => 'Apresiasi baru',
    NotificationKind.commentAdded => 'Komentar baru',
    NotificationKind.commentDeleted => 'Komentar dihapus',
    NotificationKind.critiqueAdded => 'Kritik baru',
    NotificationKind.critiqueUpdated => 'Kritik diperbarui',
    NotificationKind.critiqueDeleted => 'Kritik dihapus',
    NotificationKind.follow => 'Pengikut baru',
    NotificationKind.photoDeleted => 'Foto dihapus',
    NotificationKind.unknown => 'Aktivitas baru',
  };

  String get body {
    final actor = actorName.isEmpty ? 'Seseorang' : actorName;
    return switch (kind) {
      NotificationKind.like => isLiked == false
          ? '$actor membatalkan apresiasi (${likesCount ?? 0} suka).'
          : '$actor memberikan apresiasi (${likesCount ?? 0} suka).',
      NotificationKind.commentAdded =>
        content != null && content!.isNotEmpty ? '$actor: $content' : '$actor menambahkan komentar.',
      NotificationKind.commentDeleted =>
        'Sebuah komentar dihapus (${commentsCount ?? 0} komentar tersisa).',
      NotificationKind.critiqueAdded =>
        '$actor memberi kritik${score != null ? ' (skor ${score!.toStringAsFixed(1)})' : ''}.',
      NotificationKind.critiqueUpdated =>
        '$actor memperbarui kritik${score != null ? ' (skor ${score!.toStringAsFixed(1)})' : ''}.',
      NotificationKind.critiqueDeleted => 'Sebuah kritik dihapus.',
      NotificationKind.follow =>
        'Seseorang mengikuti kreator (${followersCount ?? 0} pengikut).',
      NotificationKind.photoDeleted => 'Sebuah foto dihapus dari platform.',
      NotificationKind.unknown => event,
    };
  }

  AppNotification markRead() => copyWith(isRead: true);

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    event: event,
    kind: kind,
    targetId: targetId,
    actorId: actorId,
    actorName: actorName,
    avatarUrl: avatarUrl,
    content: content,
    score: score,
    isLiked: isLiked,
    likesCount: likesCount,
    commentsCount: commentsCount,
    followersCount: followersCount,
    timestamp: timestamp,
    isRead: isRead ?? this.isRead,
  );
}
