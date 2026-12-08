import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/photo_model.dart';
import 'package:picflow_mobile/utils/search_filters.dart';

final _photos = [
  PhotoModel(
    idPhoto: '1',
    idUser: 'u1',
    idCategory: 1,
    categoryName: 'Street',
    title: 'Street in Tokyo',
    description: 'Golden hour reflections',
    imageUrl: 'https://example.com/1.jpg',
    thumbnailUrl: 'https://example.com/1t.jpg',
    mediumUrl: 'https://example.com/1m.jpg',
    highResUrl: 'https://example.com/1h.jpg',
    cameraMake: 'Sony',
    cameraModel: 'A7IV',
    lens: '35mm',
    likesCount: 5,
    commentsCount: 2,
    createdAt: '2026-01-02T00:00:00Z',
    creator: const PhotoCreator(idUser: 'u1', username: 'alpha'),
  ),
  PhotoModel(
    idPhoto: '2',
    idUser: 'u2',
    idCategory: 2,
    categoryName: 'Portrait',
    title: 'Studio Portrait',
    description: 'Soft light',
    imageUrl: 'https://example.com/2.jpg',
    thumbnailUrl: 'https://example.com/2t.jpg',
    mediumUrl: 'https://example.com/2m.jpg',
    highResUrl: 'https://example.com/2h.jpg',
    cameraMake: 'Canon',
    cameraModel: 'EOS R5',
    lens: '50mm',
    likesCount: 10,
    commentsCount: 1,
    createdAt: '2026-01-01T00:00:00Z',
    creator: const PhotoCreator(idUser: 'u2', username: 'beta'),
  ),
  PhotoModel(
    idPhoto: '3',
    idUser: 'u1',
    idCategory: 1,
    categoryName: 'Street',
    title: 'Morning Light',
    imageUrl: 'https://example.com/3.jpg',
    thumbnailUrl: 'https://example.com/3t.jpg',
    mediumUrl: 'https://example.com/3m.jpg',
    highResUrl: 'https://example.com/3h.jpg',
    likesCount: 1,
    commentsCount: 0,
    createdAt: '2025-12-31T00:00:00Z',
    creator: const PhotoCreator(idUser: 'u1', username: 'alpha'),
  ),
];

List<PhotoModel> search({
  String query = '',
  String categoryId = 'all',
  String gear = 'all',
  String sort = 'latest',
}) {
  return filterSearchPhotos(
    photos: _photos,
    query: query,
    categoryId: categoryId,
    gear: gear,
    sort: sort,
  );
}

void main() {
  test('query matches title, creator, gear, and category', () {
    expect(search(query: 'tokyo').map((p) => p.idPhoto), ['1']);
    expect(search(query: 'alpha').map((p) => p.idPhoto), ['1', '3']);
    expect(search(query: ' Canon ').map((p) => p.idPhoto), ['2']);
    expect(search(query: 'portrait').map((p) => p.idPhoto), ['2']);
  });

  test('category and gear filters combine', () {
    expect(search(categoryId: '1').map((p) => p.idPhoto), ['1', '3']);
    expect(search(gear: 'Other').map((p) => p.idPhoto), ['3']);
    expect(
      search(categoryId: '2', gear: 'Canon').map((p) => p.idPhoto),
      ['2'],
    );
  });

  test('sort options order results', () {
    expect(search(sort: 'popular').first.idPhoto, '2');
    expect(search(sort: 'discussed').first.idPhoto, '1');
    expect(search(sort: 'latest').first.idPhoto, '1');
  });

  test('creators are deduplicated and searchable', () {
    final creators = collectSearchCreators(_photos);
    expect(creators, hasLength(2));
    expect(
      creators.firstWhere((c) => c.idUser == 'u1').photoCount,
      2,
    );
    expect(
      filterSearchCreators(creators: creators, query: 'beta').single.username,
      'beta',
    );
  });
}
