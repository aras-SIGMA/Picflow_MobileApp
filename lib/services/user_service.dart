import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/creator_profile_model.dart';
import '../models/dashboard_model.dart';
import '../utils/constants.dart';
import 'api_service.dart';

final userServiceProvider = Provider<UserService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return UserService(apiService: apiService);
});

class UserService {
  final ApiService apiService;

  UserService({required this.apiService});

  Future<CreatorProfileModel> getPublicProfile(String idOrUsername) async {
    final response = await apiService.get(
      AppConstants.userProfile(idOrUsername),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return CreatorProfileModel.fromJson(data);
  }

  Future<Map<String, dynamic>> getFollowStatus(String id) async {
    final response = await apiService.get(
      AppConstants.userFollowStatus(id),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return {
      'is_following': data['is_following'] as bool? ?? false,
      'followers_count':
          int.tryParse(data['followers_count']?.toString() ?? '0') ?? 0,
      'following_count':
          int.tryParse(data['following_count']?.toString() ?? '0') ?? 0,
    };
  }

  Future<DashboardModel> getDashboard({String period = '30d'}) async {
    final response = await apiService.get(
      AppConstants.dashboard,
      queryParameters: {'period': period},
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return DashboardModel.fromJson(data);
  }

  Future<Map<String, dynamic>> toggleFollow(String id) async {
    final response = await apiService.post(
      AppConstants.userFollow(id),
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return {
      'is_following': data['is_following'] as bool? ?? false,
      'followers_count':
          int.tryParse(data['followers_count']?.toString() ?? '0') ?? 0,
    };
  }
}
