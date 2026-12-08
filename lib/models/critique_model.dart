class CritiqueUser {
  final String idUser;
  final String username;
  final String? avatarUrl;

  const CritiqueUser({
    required this.idUser,
    required this.username,
    this.avatarUrl,
  });

  factory CritiqueUser.fromJson(Map<String, dynamic> json) {
    return CritiqueUser(
      idUser: (json['id_user'] ?? '').toString(),
      username: (json['username'] ?? 'Reviewer').toString(),
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class CritiqueModel {
  final String idCritique;
  final String idPhoto;
  final String idUser;
  final int ratingComposition;
  final int ratingLighting;
  final int ratingColor;
  final int ratingConcept;
  final double overallScore;
  final String strengths;
  final String improvements;
  final String? createdAt;
  final String? updatedAt;
  final CritiqueUser? user;
  final bool isOwner;

  const CritiqueModel({
    required this.idCritique,
    required this.idPhoto,
    required this.idUser,
    required this.ratingComposition,
    required this.ratingLighting,
    required this.ratingColor,
    required this.ratingConcept,
    this.overallScore = 0,
    this.strengths = '',
    this.improvements = '',
    this.createdAt,
    this.updatedAt,
    this.user,
    this.isOwner = false,
  });

  factory CritiqueModel.fromJson(Map<String, dynamic> json) {
    int rating(String key) => int.tryParse(json[key]?.toString() ?? '0') ?? 0;
    final rawUser = json['user'];

    return CritiqueModel(
      idCritique: (json['id_critique'] ?? '').toString(),
      idPhoto: (json['id_photo'] ?? '').toString(),
      idUser: (json['id_user'] ?? '').toString(),
      ratingComposition: rating('rating_composition'),
      ratingLighting: rating('rating_lighting'),
      ratingColor: rating('rating_color'),
      ratingConcept: rating('rating_concept'),
      overallScore:
          double.tryParse(json['overall_score']?.toString() ?? '0') ?? 0,
      strengths: (json['strengths'] ?? '').toString(),
      improvements: (json['improvements'] ?? '').toString(),
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      user: rawUser is Map<String, dynamic>
          ? CritiqueUser.fromJson(rawUser)
          : null,
      isOwner: json['is_owner'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toPayload() => CritiqueDraft(
    ratingComposition: ratingComposition,
    ratingLighting: ratingLighting,
    ratingColor: ratingColor,
    ratingConcept: ratingConcept,
    strengths: strengths,
    improvements: improvements,
  ).toJson();
}

class CritiqueStats {
  final int totalCritiques;
  final double avgComposition;
  final double avgLighting;
  final double avgColor;
  final double avgConcept;
  final double overallAvg;

  const CritiqueStats({
    this.totalCritiques = 0,
    this.avgComposition = 0,
    this.avgLighting = 0,
    this.avgColor = 0,
    this.avgConcept = 0,
    this.overallAvg = 0,
  });

  factory CritiqueStats.fromJson(Map<String, dynamic> json) {
    double read(String key) =>
        double.tryParse(json[key]?.toString() ?? '0') ?? 0;
    return CritiqueStats(
      totalCritiques: int.tryParse(json['total_critiques']?.toString() ?? '0') ?? 0,
      avgComposition: read('avg_composition'),
      avgLighting: read('avg_lighting'),
      avgColor: read('avg_color'),
      avgConcept: read('avg_concept'),
      overallAvg: read('overall_avg'),
    );
  }
}

class CritiqueDraft {
  final int ratingComposition;
  final int ratingLighting;
  final int ratingColor;
  final int ratingConcept;
  final String strengths;
  final String improvements;

  const CritiqueDraft({
    this.ratingComposition = 4,
    this.ratingLighting = 4,
    this.ratingColor = 4,
    this.ratingConcept = 4,
    this.strengths = '',
    this.improvements = '',
  });

  Map<String, dynamic> toJson() => {
    'rating_composition': ratingComposition,
    'rating_lighting': ratingLighting,
    'rating_color': ratingColor,
    'rating_concept': ratingConcept,
    'strengths': strengths.trim(),
    'improvements': improvements.trim(),
  };

  String? validate() {
    if (strengths.trim().length < 3) {
      return 'Poin kekuatan minimal 3 karakter.';
    }
    if (strengths.trim().length > 2000) {
      return 'Poin kekuatan maksimal 2000 karakter.';
    }
    if (improvements.trim().length < 3) {
      return 'Saran perbaikan minimal 3 karakter.';
    }
    if (improvements.trim().length > 2000) {
      return 'Saran perbaikan maksimal 2000 karakter.';
    }
    return null;
  }
}
