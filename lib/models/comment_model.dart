class CommentUser {
  final String idUser;
  final String username;
  final String? avatarUrl;

  const CommentUser({
    required this.idUser,
    required this.username,
    this.avatarUrl,
  });

  factory CommentUser.fromJson(Map<String, dynamic> json) {
    return CommentUser(
      idUser: (json['id_user'] ?? '').toString(),
      username: (json['username'] ?? 'Creator').toString(),
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class CommentModel {
  final String idComment;
  final String idPhoto;
  final String idUser;
  final String content;
  final String? createdAt;
  final String? updatedAt;
  final CommentUser? user;
  final bool isOwner;

  const CommentModel({
    required this.idComment,
    required this.idPhoto,
    required this.idUser,
    required this.content,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.isOwner = false,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    return CommentModel(
      idComment: (json['id_comment'] ?? '').toString(),
      idPhoto: (json['id_photo'] ?? '').toString(),
      idUser: (json['id_user'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      user: rawUser is Map<String, dynamic>
          ? CommentUser.fromJson(rawUser)
          : null,
      isOwner: json['is_owner'] as bool? ?? false,
    );
  }
}
