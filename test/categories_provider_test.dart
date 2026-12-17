import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/category_model.dart';
import 'package:picflow_mobile/providers/categories_provider.dart';
import 'package:picflow_mobile/services/api_exception.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/category_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _FakeCategoryService extends CategoryService {
  _FakeCategoryService()
    : super(apiService: ApiService(storageService: StorageService()));

  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  bool fail = false;

  @override
  Future<CategoryModel> createCategory(String name) async {
    createCalls++;
    if (fail) {
      throw ApiException(message: 'Data already exists', statusCode: 409);
    }
    return CategoryModel(idCategory: 3, name: name, slug: 'portrait');
  }

  @override
  Future<CategoryModel> updateCategory(dynamic id, String name) async {
    updateCalls++;
    return CategoryModel(idCategory: 1, name: name, slug: 'street');
  }

  @override
  Future<void> deleteCategory(dynamic id) async {
    deleteCalls++;
  }
}

class _FakePhotoService extends PhotoService {
  _FakePhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  int getCategoriesCalls = 0;

  @override
  Future<List<CategoryModel>> getCategories() async {
    getCategoriesCalls++;
    return const [CategoryModel(idCategory: 1, name: 'Street')];
  }
}

void main() {
  test('admin mutations refresh categories and surface backend errors', () async {
    final categoryService = _FakeCategoryService();
    final photoService = _FakePhotoService();
    final container = ProviderContainer(
      overrides: [
        categoryServiceProvider.overrideWithValue(categoryService),
        photoServiceProvider.overrideWithValue(photoService),
      ],
    );
    addTearDown(container.dispose);

    await container.read(categoriesProvider.future);
    expect(photoService.getCategoriesCalls, 1);

    final notifier = container.read(categoryAdminProvider.notifier);

    expect(await notifier.create('Portrait'), isTrue);
    expect(categoryService.createCalls, 1);
    expect(
      container.read(categoryAdminProvider).successMessage,
      'Kategori berhasil ditambahkan.',
    );
    await container.read(categoriesProvider.future);
    expect(photoService.getCategoriesCalls, 2);

    expect(await notifier.update(1, 'Street Photo'), isTrue);
    expect(await notifier.remove(1), isTrue);
    expect(categoryService.updateCalls, 1);
    expect(categoryService.deleteCalls, 1);

    categoryService.fail = true;
    expect(await notifier.create('Portrait'), isFalse);
    expect(
      container.read(categoryAdminProvider).errorMessage,
      'Data already exists',
    );

    expect(await notifier.create('   '), isFalse);
    expect(
      container.read(categoryAdminProvider).errorMessage,
      'Nama kategori wajib diisi.',
    );
  });
}
