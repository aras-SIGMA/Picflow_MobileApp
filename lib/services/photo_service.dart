import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/category_model.dart';
import '../models/comment_model.dart';
import '../models/critique_model.dart';
import '../models/photo_model.dart';
import '../utils/constants.dart';
import 'api_service.dart';

final photoServiceProvider = Provider<PhotoService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return PhotoService(apiService: apiService);
});

class PhotoService {
  final ApiService apiService;

  PhotoService({required this.apiService});

  /// Fetch all available photographic genre categories
  Future<List<CategoryModel>> getCategories() async {
    final response = await apiService.get(AppConstants.categories, auth: false);

    final rawList = response['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Fetch feed photos with optional feed filter ('explore', 'trending', 'following') and category ID.
  Future<List<PhotoModel>> getPhotos({
    String feed = 'explore',
    dynamic categoryId,
    String? userId,
    String? q,
    String? gear,
    String? sort,
  }) async {
    final queryParams = <String, dynamic>{'feed': feed};

    if (categoryId != null &&
        categoryId != 'all' &&
        categoryId.toString().isNotEmpty) {
      queryParams['category_id'] = categoryId;
    }

    if (userId != null && userId.isNotEmpty) {
      queryParams['user_id'] = userId;
    }

    if (q != null && q.trim().isNotEmpty) {
      queryParams['q'] = q.trim();
    }
    if (gear != null && gear.isNotEmpty && gear != 'all' && gear != 'Other') {
      queryParams['gear'] = gear;
    }
    if (sort != null && sort.isNotEmpty && sort != 'latest') {
      queryParams['sort'] = sort;
    }

    final response = await apiService.get(
      AppConstants.photos,
      queryParameters: queryParams,
      auth: true,
    );

    final rawList = response['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => PhotoModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Fetch single photo detail with complete EXIF and ownership flag
  Future<PhotoModel> getPhotoDetail(dynamic photoId) async {
    final response = await apiService.get(
      AppConstants.photoDetail(photoId),
      auth: true,
    );

    final data = response['data'] as Map<String, dynamic>;
    return PhotoModel.fromJson(data);
  }

  /// Toggle like status on a photo.
  Future<Map<String, dynamic>> toggleLike(dynamic photoId) async {
    final response = await apiService.post(
      AppConstants.photoLike(photoId),
      auth: true,
    );
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Fetch comments for a photo (oldest first).
  Future<List<CommentModel>> getComments(dynamic photoId) async {
    final response = await apiService.get(
      AppConstants.photoComments(photoId),
      auth: true,
    );
    final rawList = response['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => CommentModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Add a comment and return the new comment with the updated count.
  Future<Map<String, dynamic>> addComment(
    dynamic photoId,
    String content,
  ) async {
    final response = await apiService.post(
      AppConstants.photoComments(photoId),
      body: {'content': content.trim()},
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final rawComment = data['comment'] as Map<String, dynamic>? ?? {};
    return {
      'comment': CommentModel.fromJson(rawComment),
      'comments_count':
          int.tryParse(data['comments_count']?.toString() ?? '0') ?? 0,
    };
  }

  /// Delete a comment and return the updated count.
  Future<int> deleteComment(dynamic photoId, dynamic commentId) async {
    final response = await apiService.delete(
      AppConstants.photoComment(photoId, commentId),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return int.tryParse(data['comments_count']?.toString() ?? '0') ?? 0;
  }

  /// Fetch critiques and aggregate pillar stats for a photo.
  Future<Map<String, dynamic>> getCritiques(dynamic photoId) async {
    final response = await apiService.get(
      AppConstants.photoCritiques(photoId),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final rawCritiques = data['critiques'] as List<dynamic>? ?? [];
    final rawStats = data['stats'] as Map<String, dynamic>? ?? {};
    final List<CritiqueModel> critiques = rawCritiques
        .map((item) => CritiqueModel.fromJson(item as Map<String, dynamic>))
        .toList();
    return {
      'critiques': critiques,
      'stats': CritiqueStats.fromJson(rawStats),
    };
  }

  /// Submit a four-pillar critique.
  Future<CritiqueModel> addCritique(
    dynamic photoId,
    CritiqueDraft draft,
  ) async {
    final response = await apiService.post(
      AppConstants.photoCritiques(photoId),
      body: draft.toJson(),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return CritiqueModel.fromJson(data);
  }

  /// Update the current user's critique.
  Future<CritiqueModel> updateCritique(
    dynamic photoId,
    dynamic critiqueId,
    CritiqueDraft draft,
  ) async {
    final response = await apiService.put(
      AppConstants.photoCritique(photoId, critiqueId),
      body: draft.toJson(),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return CritiqueModel.fromJson(data);
  }

  /// Delete a critique (author, photo owner, or admin).
  Future<void> deleteCritique(dynamic photoId, dynamic critiqueId) async {
    await apiService.delete(
      AppConstants.photoCritique(photoId, critiqueId),
      auth: true,
    );
  }

  /// Upload a new photo with image file, title, category ID, and optional description.
  Future<PhotoModel> uploadPhoto({
    required File imageFile,
    required String title,
    required int categoryId,
    String? description,
  }) async {
    final multipartFile = await http.MultipartFile.fromPath(
      'image',
      imageFile.path,
    );

    final fields = <String, String>{
      'title': title.trim(),
      'id_category': categoryId.toString(),
    };

    if (description != null && description.trim().isNotEmpty) {
      fields['description'] = description.trim();
    }

    final response = await apiService.multipart(
      AppConstants.photos,
      method: 'POST',
      fields: fields,
      files: [multipartFile],
      auth: true,
    );

    final data = response['data'] as Map<String, dynamic>;
    return PhotoModel.fromJson(data);
  }

  /// Upload a short video with the same metadata fields as a photo.
  Future<PhotoModel> uploadVideo({
    required File videoFile,
    required String title,
    required int categoryId,
    String? description,
  }) async {
    final multipartFile = await http.MultipartFile.fromPath(
      'video',
      videoFile.path,
    );

    final fields = <String, String>{
      'title': title.trim(),
      'id_category': categoryId.toString(),
    };
    if (description != null && description.trim().isNotEmpty) {
      fields['description'] = description.trim();
    }

    final response = await apiService.multipart(
      AppConstants.photosVideo,
      method: 'POST',
      fields: fields,
      files: [multipartFile],
      auth: true,
    );

    final data = response['data'] as Map<String, dynamic>;
    return PhotoModel.fromJson(data);
  }

  /// Fetch all photos uploaded by the authenticated creator
  Future<List<PhotoModel>> getUserPhotos() async {
    return getPhotos(feed: 'my');
  }

  /// Update photo metadata (title, category ID, optional description)
  Future<PhotoModel> updatePhoto({
    required dynamic photoId,
    required String title,
    required int categoryId,
    String? description,
  }) async {
    final payload = <String, dynamic>{
      'title': title.trim(),
      'id_category': categoryId,
      'description': description?.trim() ?? '',
    };

    final response = await apiService.put(
      AppConstants.photoDetail(photoId),
      body: payload,
      auth: true,
    );

    final data = response['data'] as Map<String, dynamic>;
    return PhotoModel.fromJson(data);
  }

  /// Delete a photo by ID
  Future<void> deletePhoto(dynamic photoId) async {
    await apiService.delete(AppConstants.photoDetail(photoId), auth: true);
  }
}
