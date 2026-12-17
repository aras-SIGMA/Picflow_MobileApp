import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category_model.dart';
import '../services/api_exception.dart';
import '../services/category_service.dart';
import '../services/photo_service.dart';

final categoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  final photoService = ref.watch(photoServiceProvider);
  return await photoService.getCategories();
});

class CategoryAdminState {
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  const CategoryAdminState({
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  CategoryAdminState copyWith({
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return CategoryAdminState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

final categoryAdminProvider =
    StateNotifierProvider<CategoryAdminNotifier, CategoryAdminState>((ref) {
  return CategoryAdminNotifier(
    service: ref.watch(categoryServiceProvider),
    ref: ref,
  );
});

class CategoryAdminNotifier extends StateNotifier<CategoryAdminState> {
  final CategoryService service;
  final Ref ref;

  CategoryAdminNotifier({required this.service, required this.ref})
    : super(const CategoryAdminState());

  Future<bool> create(String name) {
    if (name.trim().isEmpty) return _fail('Nama kategori wajib diisi.');
    return _mutate(() async {
      await service.createCategory(name.trim());
    }, 'Kategori berhasil ditambahkan.');
  }

  Future<bool> update(dynamic id, String name) {
    if (name.trim().isEmpty) return _fail('Nama kategori wajib diisi.');
    return _mutate(() async {
      await service.updateCategory(id, name.trim());
    }, 'Kategori berhasil diperbarui.');
  }

  Future<bool> remove(dynamic id) => _mutate(() async {
    await service.deleteCategory(id);
  }, 'Kategori berhasil dihapus.');

  Future<bool> _fail(String message) async {
    state = state.copyWith(errorMessage: message, clearSuccess: true);
    return false;
  }

  Future<bool> _mutate(Future<void> Function() action, String success) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await action();
      ref.invalidate(categoriesProvider);
      state = state.copyWith(isSubmitting: false, successMessage: success);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menyimpan kategori. Silakan coba lagi.',
      );
      return false;
    }
  }
}
