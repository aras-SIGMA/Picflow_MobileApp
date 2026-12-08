import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/photo_model.dart';
import '../services/photo_service.dart';

/// Search uses the full explore feed; filtering happens locally because the
/// backend does not expose a search query parameter.
final searchSourceProvider = FutureProvider<List<PhotoModel>>((ref) async {
  final photoService = ref.watch(photoServiceProvider);
  return photoService.getPhotos(feed: 'explore');
});
