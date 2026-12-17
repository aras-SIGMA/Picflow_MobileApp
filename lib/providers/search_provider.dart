import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/photo_model.dart';
import '../services/photo_service.dart';

/// Filter values sent to `GET /photos`. Local filtering remains in place so
/// older backends that ignore these parameters still return usable results.
class SearchApiFilters {
  const SearchApiFilters({
    this.query = '',
    this.gear = 'all',
    this.sort = 'latest',
  });

  final String query;
  final String gear;
  final String sort;

  @override
  bool operator ==(Object other) =>
      other is SearchApiFilters &&
      other.query == query &&
      other.gear == gear &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(query, gear, sort);
}

final searchApiFiltersProvider = StateProvider<SearchApiFilters>((_) {
  return const SearchApiFilters();
});

/// Search uses the explore feed. The server narrows results when it supports
/// `q`/`gear`/`sort`; SearchScreen still applies the local filters as fallback.
final searchSourceProvider = FutureProvider<List<PhotoModel>>((ref) async {
  final photoService = ref.watch(photoServiceProvider);
  final filters = ref.watch(searchApiFiltersProvider);
  return photoService.getPhotos(
    feed: 'explore',
    q: filters.query,
    gear: filters.gear,
    sort: filters.sort,
  );
});
