import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categories_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_typography.dart';

class CategoryManagementScreen extends ConsumerStatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  ConsumerState<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState
    extends ConsumerState<CategoryManagementScreen> {
  final _nameController = TextEditingController();
  dynamic _editingId;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startEdit(CategoryModel category) {
    setState(() {
      _editingId = category.idCategory;
      _nameController.text = category.name;
    });
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _nameController.clear();
    });
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Nama kategori wajib diisi.');
      return;
    }

    final notifier = ref.read(categoryAdminProvider.notifier);
    final success = _editingId == null
        ? await notifier.create(name)
        : await notifier.update(_editingId, name);
    if (!mounted) return;

    if (success) {
      _resetForm();
    } else {
      final message = ref.read(categoryAdminProvider).errorMessage;
      if (message != null) _showMessage(message);
    }
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus Kategori', style: AppTypography.subheading),
        content: Text(
          'Hapus kategori "${category.name}"? Kategori yang masih dipakai foto tidak bisa dihapus.',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(categoryAdminProvider.notifier)
        .remove(category.idCategory);
    if (!mounted) return;

    if (!success) {
      final message = ref.read(categoryAdminProvider).errorMessage;
      if (message != null) _showMessage(message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    if (authState.user?.isAdmin != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Kategori')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Halaman ini hanya tersedia untuk admin.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyRegular.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
      );
    }

    final categoriesAsync = ref.watch(categoriesProvider);
    final adminState = ref.watch(categoryAdminProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Kelola Kategori',
          style: AppTypography.subheading.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (adminState.errorMessage != null)
              _banner(adminState.errorMessage!, AppColors.danger),
            if (adminState.successMessage != null)
              _banner(adminState.successMessage!, AppColors.success),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      enabled: !adminState.isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Nama kategori',
                        border: OutlineInputBorder(),
                      ),
                      style: AppTypography.bodyRegular,
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: adminState.isSubmitting ? null : _submit,
                    child: Text(
                      _editingId == null ? 'Tambah' : 'Simpan',
                    ),
                  ),
                  if (_editingId != null) ...[
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: adminState.isSubmitting ? null : _resetForm,
                      child: const Text('Batal'),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: categoriesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Gagal memuat kategori.',
                        style: AppTypography.bodyRegular,
                      ),
                      TextButton(
                        onPressed: () => ref.refresh(categoriesProvider),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
                data: (categories) {
                  if (categories.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Belum ada kategori.',
                        style: AppTypography.bodyRegular.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    category.name,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    category.slug ?? '',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textFaint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: adminState.isSubmitting
                                  ? null
                                  : () => _startEdit(category),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Sunting'),
                            ),
                            TextButton.icon(
                              onPressed: adminState.isSubmitting
                                  ? null
                                  : () => _confirmDelete(category),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                                color: AppColors.danger,
                              ),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner(String message, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.surfaceSubtle,
      child: Text(
        message,
        style: AppTypography.caption.copyWith(color: color),
      ),
    );
  }
}
