import '../models/photo_model.dart';

const List<String> searchGearBrands = [
  'Sony',
  'Canon',
  'Fujifilm',
  'Nikon',
  'Leica',
  'Hasselblad',
  'Panasonic',
  'Other',
];

const List<String> searchSortOptions = ['latest', 'popular', 'discussed'];

class CreatorSearchResult {
  final String idUser;
  final String username;
  final String? avatarUrl;
  final int photoCount;
  final PhotoModel latestPhoto;

  const CreatorSearchResult({
    required this.idUser,
    required this.username,
    this.avatarUrl,
    required this.photoCount,
    required this.latestPhoto,
  });
}

List<PhotoModel> filterSearchPhotos({
  required List<PhotoModel> photos,
  required String query,
  required String categoryId,
  required String gear,
  required String sort,
}) {
  final q = query.trim().toLowerCase();

  final result = photos.where((photo) {
    final matchesCategory =
        categoryId == 'all' || photo.idCategory?.toString() == categoryId;

    final matchesGear = switch (gear) {
      'all' => true,
      'Other' =>
          (photo.cameraMake == null || photo.cameraMake!.isEmpty) &&
          (photo.cameraModel == null || photo.cameraModel!.isEmpty),
      _ => [
            photo.cameraMake,
            photo.cameraModel,
            photo.lens,
          ].any((value) => value?.toLowerCase().contains(gear.toLowerCase()) ?? false),
    };

    final matchesQuery =
        q.isEmpty ||
        photo.title.toLowerCase().contains(q) ||
        (photo.description?.toLowerCase().contains(q) ?? false) ||
        (photo.creator?.username.toLowerCase().contains(q) ?? false) ||
        (photo.cameraMake?.toLowerCase().contains(q) ?? false) ||
        (photo.cameraModel?.toLowerCase().contains(q) ?? false) ||
        (photo.lens?.toLowerCase().contains(q) ?? false) ||
        (photo.categoryName?.toLowerCase().contains(q) ?? false);

    return matchesCategory && matchesGear && matchesQuery;
  }).toList();

  switch (sort) {
    case 'popular':
      result.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    case 'discussed':
      result.sort((a, b) => b.commentsCount.compareTo(a.commentsCount));
    case 'latest':
    default:
      result.sort((a, b) => _createdAt(b).compareTo(_createdAt(a)));
  }

  return result;
}

DateTime _createdAt(PhotoModel photo) =>
    DateTime.tryParse(photo.createdAt ?? '') ??
    DateTime.fromMillisecondsSinceEpoch(0);

List<CreatorSearchResult> collectSearchCreators(List<PhotoModel> photos) {
  final byUser = <String, CreatorSearchResult>{};
  for (final photo in photos) {
    final username = photo.creator?.username;
    if (username == null || username.isEmpty) continue;

    final id = photo.creator!.idUser.isNotEmpty
        ? photo.creator!.idUser
        : photo.idUser;
    final existing = byUser[id];
    if (existing == null) {
      byUser[id] = CreatorSearchResult(
        idUser: id,
        username: username,
        avatarUrl: photo.creator!.avatarUrl,
        photoCount: 1,
        latestPhoto: photo,
      );
    } else {
      byUser[id] = CreatorSearchResult(
        idUser: existing.idUser,
        username: existing.username,
        avatarUrl: existing.avatarUrl ?? photo.creator!.avatarUrl,
        photoCount: existing.photoCount + 1,
        latestPhoto: existing.latestPhoto,
      );
    }
  }
  return byUser.values.toList();
}

List<CreatorSearchResult> filterSearchCreators({
  required List<CreatorSearchResult> creators,
  required String query,
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return creators;
  return creators
      .where((creator) => creator.username.toLowerCase().contains(q))
      .toList();
}
