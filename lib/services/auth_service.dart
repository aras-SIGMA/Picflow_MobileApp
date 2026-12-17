import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../utils/constants.dart';
import 'api_exception.dart';
import 'api_service.dart';
import 'storage_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return AuthService(apiService: apiService, storageService: storageService);
});

class AuthService {
  final ApiService apiService;
  final StorageService storageService;

  AuthService({required this.apiService, required this.storageService});

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await apiService.post(
      AppConstants.login,
      body: {'email': email.trim(), 'password': password},
      auth: false,
    );

    final data = response['data'] as Map<String, dynamic>;
    final authResponse = AuthResponse.fromJson(data);

    if (authResponse.token != null && authResponse.token!.isNotEmpty) {
      await storageService.saveToken(authResponse.token!);
    }

    return authResponse.user;
  }

  Future<UserModel> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await apiService.post(
      AppConstants.register,
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
      },
      auth: false,
    );

    final data = response['data'] as Map<String, dynamic>;
    final authResponse = AuthResponse.fromJson(data);

    if (authResponse.token != null && authResponse.token!.isNotEmpty) {
      await storageService.saveToken(authResponse.token!);
    }

    return authResponse.user;
  }

  Future<UserModel> getMe() async {
    final response = await apiService.get(AppConstants.me, auth: true);

    final data = response['data'] as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? bio,
    String? username,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName.trim().isEmpty ? null : fullName.trim();
    if (bio != null) body['bio'] = bio.trim().isEmpty ? null : bio.trim();
    if (username != null) body['username'] = username.trim().toLowerCase();

    final response = await apiService.put(
      AppConstants.profile,
      body: body,
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return UserModel.fromJson(data);
  }

  Future<String> uploadProfilePicture(XFile file) async {
    const maxBytes = 25 * 1024 * 1024;
    final allowedExtensions = {
      'jpg',
      'jpeg',
      'png',
      'webp',
      'gif',
      'tif',
      'tiff',
    };
    final extension = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : '';
    if (!allowedExtensions.contains(extension)) {
      throw ApiException(
        message: 'Only image files are allowed (jpg, jpeg, png, webp, gif, tiff)',
        statusCode: 400,
      );
    }
    if (await file.length() > maxBytes) {
      throw ApiException(
        message: 'Image too large (max 25MB)',
        statusCode: 400,
      );
    }

    final response = await apiService.multipart(
      AppConstants.authProfilePicture,
      method: 'PUT',
      files: [
        await http.MultipartFile.fromPath(
          'image',
          file.path,
          filename: file.name,
        ),
      ],
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return (data['profile_picture_url'] ?? '').toString();
  }

  Future<bool> hasStoredToken() async {
    return await storageService.hasToken();
  }

  Future<void> logout() async {
    try {
      await apiService.post(AppConstants.authLogout, auth: true);
    } on ApiException {
      // Server session cleanup is best-effort: local logout must still happen.
    } finally {
      await storageService.deleteToken();
    }
  }
}
