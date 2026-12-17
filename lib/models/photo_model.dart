class PhotoCreator {
  final String idUser;
  final String username;
  final String? avatarUrl;

  const PhotoCreator({
    required this.idUser,
    required this.username,
    this.avatarUrl,
  });

  factory PhotoCreator.fromJson(Map<String, dynamic> json) {
    return PhotoCreator(
      idUser: (json['id_user'] ?? json['id'] ?? '').toString(),
      username: (json['username'] ?? 'Creator').toString(),
      avatarUrl: (json['avatar_url'] ?? json['profile_picture_url']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id_user': idUser, 'username': username, 'avatar_url': avatarUrl};
  }
}

class PhotoModel {
  final dynamic idPhoto;
  final String idUser;
  final int? idCategory;
  final String? categoryName;
  final String title;
  final String? description;
  final String imageUrl;
  final String thumbnailUrl;
  final String mediumUrl;
  final String highResUrl;
  final String mediaType;
  final String? videoUrl;
  final double? duration;
  final String? cloudinaryPublicId;
  final int? width;
  final int? height;
  final String? cameraMake;
  final String? cameraModel;
  final String? lens;
  final String? focalLength;
  final String? aperture;
  final String? shutterSpeed;
  final String? iso;
  final String? takenAt;
  final String? createdAt;
  final String? updatedAt;
  final int likesCount;
  final int commentsCount;
  final bool isLiked;
  final bool isOwner;
  final PhotoCreator? creator;

  const PhotoModel({
    required this.idPhoto,
    required this.idUser,
    this.idCategory,
    this.categoryName,
    required this.title,
    this.description,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.mediumUrl,
    required this.highResUrl,
    this.mediaType = 'image',
    this.videoUrl,
    this.duration,
    this.cloudinaryPublicId,
    this.width,
    this.height,
    this.cameraMake,
    this.cameraModel,
    this.lens,
    this.focalLength,
    this.aperture,
    this.shutterSpeed,
    this.iso,
    this.takenAt,
    this.createdAt,
    this.updatedAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.isLiked = false,
    this.isOwner = false,
    this.creator,
  });

  /// Video items keep a poster in [imageUrl], so older clients still render
  /// them as photos even when they do not know about [mediaType].
  bool get isVideo => mediaType == 'video' || (videoUrl?.isNotEmpty ?? false);

  /// Short camera and exposure summary badge string (e.g. "SONY A7M4 • f/2.8 • 1/500s").
  String get cameraBadgeText {
    final parts = <String>[];
    if (cameraModel != null && cameraModel!.isNotEmpty) {
      parts.add(cameraModel!);
    } else if (cameraMake != null && cameraMake!.isNotEmpty) {
      parts.add(cameraMake!);
    }
    if (aperture != null && aperture!.isNotEmpty) {
      parts.add(aperture!);
    }
    if (shutterSpeed != null && shutterSpeed!.isNotEmpty) {
      parts.add(shutterSpeed!);
    }
    return parts.isEmpty ? 'sRGB Capture' : parts.join(' • ');
  }

  /// Formatted date string for shot taken timestamp (e.g., "12 Mar 2024, 14:30").
  String get formattedTakenAt {
    if (takenAt == null || takenAt!.trim().isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(takenAt!);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final day = date.day.toString().padLeft(2, '0');
      final month = months[date.month - 1];
      final year = date.year;
      final hour = date.hour.toString().padLeft(2, '0');
      final min = date.minute.toString().padLeft(2, '0');
      return '$day $month $year, $hour:$min';
    } catch (_) {
      return takenAt!;
    }
  }

  /// Check whether photo contains any optical EXIF parameter.
  bool get hasAnyExif {
    return (cameraMake != null && cameraMake!.isNotEmpty) ||
        (cameraModel != null && cameraModel!.isNotEmpty) ||
        (lens != null && lens!.isNotEmpty) ||
        (focalLength != null && focalLength!.isNotEmpty) ||
        (aperture != null && aperture!.isNotEmpty) ||
        (shutterSpeed != null && shutterSpeed!.isNotEmpty) ||
        (iso != null && iso!.isNotEmpty) ||
        (takenAt != null && takenAt!.isNotEmpty);
  }

  factory PhotoModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id_photo'] ?? json['id'] ?? '0';
    final id = rawId is int ? rawId : (int.tryParse(rawId.toString()) ?? rawId);

    final imgUrl = (json['image_url'] ?? '').toString();
    final thumbUrl = (json['thumbnail_url'] ?? imgUrl).toString();
    final medUrl = (json['medium_url'] ?? imgUrl).toString();
    final hiResUrl = (json['high_res_url'] ?? imgUrl).toString();

    PhotoCreator? creatorObj;
    if (json['creator'] is Map<String, dynamic>) {
      creatorObj = PhotoCreator.fromJson(
        json['creator'] as Map<String, dynamic>,
      );
    } else if (json['profiles'] is Map<String, dynamic>) {
      creatorObj = PhotoCreator.fromJson(
        json['profiles'] as Map<String, dynamic>,
      );
    }

    return PhotoModel(
      idPhoto: id,
      idUser: (json['id_user'] ?? json['user_id'] ?? '').toString(),
      idCategory: json['id_category'] is int
          ? json['id_category'] as int
          : int.tryParse(
              json['id_category']?.toString() ??
                  json['category_id']?.toString() ??
                  '',
            ),
      categoryName: json['category_name'] as String?,
      title: (json['title'] ?? 'Untitled').toString(),
      description: json['description']?.toString(),
      imageUrl: imgUrl,
      thumbnailUrl: thumbUrl.isNotEmpty ? thumbUrl : imgUrl,
      mediumUrl: medUrl.isNotEmpty ? medUrl : imgUrl,
      highResUrl: hiResUrl.isNotEmpty ? hiResUrl : imgUrl,
      mediaType: (json['media_type'] ?? 'image').toString(),
      videoUrl: json['video_url']?.toString(),
      duration: json['duration'] == null
          ? null
          : double.tryParse(json['duration'].toString()),
      cloudinaryPublicId: json['cloudinary_public_id'] as String?,
      width: json['width'] is int
          ? json['width'] as int
          : int.tryParse(json['width']?.toString() ?? ''),
      height: json['height'] is int
          ? json['height'] as int
          : int.tryParse(json['height']?.toString() ?? ''),
      cameraMake: json['camera_make']?.toString(),
      cameraModel: json['camera_model']?.toString(),
      lens: json['lens']?.toString(),
      focalLength: json['focal_length']?.toString(),
      aperture: json['aperture']?.toString(),
      shutterSpeed: json['shutter_speed']?.toString(),
      iso: json['iso']?.toString(),
      takenAt: json['taken_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      likesCount: json['likes_count'] is int
          ? json['likes_count'] as int
          : int.tryParse(json['likes_count']?.toString() ?? '0') ?? 0,
      commentsCount: json['comments_count'] is int
          ? json['comments_count'] as int
          : int.tryParse(json['comments_count']?.toString() ?? '0') ?? 0,
      isLiked: json['is_liked'] == true,
      isOwner: json['is_owner'] == true,
      creator: creatorObj,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_photo': idPhoto,
      'id_user': idUser,
      'id_category': idCategory,
      'category_name': categoryName,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'thumbnail_url': thumbnailUrl,
      'medium_url': mediumUrl,
      'high_res_url': highResUrl,
      'media_type': mediaType,
      'video_url': videoUrl,
      'duration': duration,
      'cloudinary_public_id': cloudinaryPublicId,
      'width': width,
      'height': height,
      'camera_make': cameraMake,
      'camera_model': cameraModel,
      'lens': lens,
      'focal_length': focalLength,
      'aperture': aperture,
      'shutter_speed': shutterSpeed,
      'iso': iso,
      'taken_at': takenAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'is_liked': isLiked,
      'is_owner': isOwner,
      'creator': creator?.toJson(),
    };
  }

  PhotoModel copyWith({
    dynamic idPhoto,
    String? idUser,
    int? idCategory,
    String? categoryName,
    String? title,
    String? description,
    String? imageUrl,
    String? thumbnailUrl,
    String? mediumUrl,
    String? highResUrl,
    String? mediaType,
    String? videoUrl,
    double? duration,
    String? cloudinaryPublicId,
    int? width,
    int? height,
    String? cameraMake,
    String? cameraModel,
    String? lens,
    String? focalLength,
    String? aperture,
    String? shutterSpeed,
    String? iso,
    String? takenAt,
    String? createdAt,
    String? updatedAt,
    int? likesCount,
    int? commentsCount,
    bool? isLiked,
    bool? isOwner,
    PhotoCreator? creator,
  }) {
    return PhotoModel(
      idPhoto: idPhoto ?? this.idPhoto,
      idUser: idUser ?? this.idUser,
      idCategory: idCategory ?? this.idCategory,
      categoryName: categoryName ?? this.categoryName,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      mediumUrl: mediumUrl ?? this.mediumUrl,
      highResUrl: highResUrl ?? this.highResUrl,
      mediaType: mediaType ?? this.mediaType,
      videoUrl: videoUrl ?? this.videoUrl,
      duration: duration ?? this.duration,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      width: width ?? this.width,
      height: height ?? this.height,
      cameraMake: cameraMake ?? this.cameraMake,
      cameraModel: cameraModel ?? this.cameraModel,
      lens: lens ?? this.lens,
      focalLength: focalLength ?? this.focalLength,
      aperture: aperture ?? this.aperture,
      shutterSpeed: shutterSpeed ?? this.shutterSpeed,
      iso: iso ?? this.iso,
      takenAt: takenAt ?? this.takenAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isLiked: isLiked ?? this.isLiked,
      isOwner: isOwner ?? this.isOwner,
      creator: creator ?? this.creator,
    );
  }
}
