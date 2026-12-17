import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category_model.dart';
import '../utils/constants.dart';
import 'api_service.dart';

final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService(apiService: ref.watch(apiServiceProvider));
});

/// Admin-only category mutations. Reads still go through PhotoService.getCategories.
class CategoryService {
  final ApiService apiService;

  CategoryService({required this.apiService});

  Future<CategoryModel> createCategory(String name) async {
    final response = await apiService.post(
      AppConstants.categories,
      body: {'name': name.trim()},
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return CategoryModel.fromJson(data);
  }

  Future<CategoryModel> updateCategory(dynamic id, String name) async {
    final response = await apiService.put(
      AppConstants.category(id),
      body: {'name': name.trim()},
      auth: true,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return CategoryModel.fromJson(data);
  }

  Future<void> deleteCategory(dynamic id) async {
    await apiService.delete(AppConstants.category(id), auth: true);
  }
}
