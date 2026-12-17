import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/category_model.dart';
import '../../models/photo_model.dart';
import '../../providers/categories_provider.dart';
import '../../providers/search_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_typography.dart';
import '../../utils/search_filters.dart';
import '../../widgets/photo_card.dart';
import '../photo_detail/photo_detail_screen.dart';
import '../profile/creator_profile_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;

  const SearchScreen({super.key, this.initialQuery = ''});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const _suggestions = [
    'Sony A7IV',
    'Fujifilm',
    '35mm',
    'Street',
    'Landscape',
    'Canon EOS R5',
    'Leica',
    'Portrait',
    '50mm',
    'Golden Hour',
  ];

  late final TextEditingController _controller;
  String _query = '';
  String _category = 'all';
  String _gear = 'all';
  String _sort = 'latest';
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    _controller = TextEditingController(text: _query);
    _syncServerFilters();
  }

  /// Push committed filter values to the server query. Free-text typing stays
  /// local until submit to avoid one request per keystroke.
  void _syncServerFilters() {
    ref.read(searchApiFiltersProvider.notifier).state = SearchApiFilters(
      query: _query.trim(),
      gear: _gear,
      sort: _sort,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) => setState(() => _query = value);

  void _clearQuery() {
    _controller.clear();
    _setQuery('');
    _syncServerFilters();
  }

  void _showCreatorPhotos(CreatorSearchResult creator) {
    setState(() {
      _query = creator.username;
      _controller.text = creator.username;
      _tab = 0;
    });
    _syncServerFilters();
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> values,
    required Map<String, String> labels,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
          DropdownButton<String>(
            value: value,
            underline: const SizedBox(),
            isDense: true,
            borderRadius: BorderRadius.circular(8),
            style: AppTypography.caption.copyWith(color: AppColors.textMain),
            items: [
              for (final item in values)
                DropdownMenuItem<String>(
                  value: item,
                  child: Text(labels[item] ?? item),
                ),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(List<CategoryModel> categories) {
    final categoryValues = <String>['all', ...categories.map((c) => c.idCategory.toString())];
    final categoryLabels = <String, String>{
      'all': 'Semua',
      for (final category in categories)
        category.idCategory.toString(): category.name,
    };
    final gearLabels = <String, String>{
      'all': 'Semua',
      for (final brand in searchGearBrands) brand: brand,
    };
    final sortLabels = <String, String>{
      'latest': 'Terbaru',
      'popular': 'Terpopuler',
      'discussed': 'Terbanyak dikomentari',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildDropdown(
              label: 'Genre',
              value: _category,
              values: categoryValues,
              labels: categoryLabels,
              onChanged: (value) =>
                  setState(() => _category = value ?? 'all'),
            ),
            const SizedBox(width: 8),
            _buildDropdown(
              label: 'Gear',
              value: _gear,
              values: ['all', ...searchGearBrands],
              labels: gearLabels,
              onChanged: (value) {
                setState(() => _gear = value ?? 'all');
                _syncServerFilters();
              },
            ),
            const SizedBox(width: 8),
            _buildDropdown(
              label: 'Urut',
              value: _sort,
              values: searchSortOptions,
              labels: sortLabels,
              onChanged: (value) {
                setState(() => _sort = value ?? 'latest');
                _syncServerFilters();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    if (_query.trim().isNotEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _suggestions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final suggestion = _suggestions[index];
          return ActionChip(
            label: Text(
              suggestion,
              style: AppTypography.caption.copyWith(color: AppColors.primary),
            ),
            backgroundColor: AppColors.surfaceElevated,
            side: const BorderSide(color: AppColors.surfaceBorder),
            onPressed: () {
              _controller.text = suggestion;
              _setQuery(suggestion);
              _syncServerFilters();
            },
          );
        },
      ),
    );
  }

  Widget _buildTabs(int photoCount, int creatorCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _SearchTabButton(
            title: 'Foto ($photoCount)',
            isActive: _tab == 0,
            onTap: () => setState(() => _tab = 0),
          ),
          const SizedBox(width: 8),
          _SearchTabButton(
            title: 'Kreator ($creatorCount)',
            isActive: _tab == 1,
            onTap: () => setState(() => _tab = 1),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    List<PhotoModel> photos,
    List<CreatorSearchResult> creators,
  ) {
    if (_tab == 1) {
      if (creators.isEmpty) {
        return _emptyState(Icons.people_outline, 'Kreator tidak ditemukan.');
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: creators.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final creator = creators[index];
          final avatarUrl = creator.avatarUrl;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.surfaceSubtle,
              backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                  ? CachedNetworkImageProvider(avatarUrl)
                  : null,
              child: avatarUrl == null || avatarUrl.isEmpty
                  ? Text(creator.username.substring(0, 1).toUpperCase())
                  : null,
            ),
            title: Text(
              creator.username,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              '${creator.photoCount} karya',
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
            trailing: IconButton(
              tooltip: 'Lihat profil kreator',
              icon: const Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreatorProfileScreen(
                      identifier: creator.idUser,
                    ),
                  ),
                );
              },
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppColors.surfaceBorder),
            ),
            onTap: () => _showCreatorPhotos(creator),
          );
        },
      );
    }

    if (photos.isEmpty) {
      return _emptyState(Icons.search_off_rounded, 'Foto tidak ditemukan.');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: photos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final photo = photos[index];
        return PhotoCard(
          photo: photo,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PhotoDetailScreen(
                  photoId: photo.idPhoto,
                  initialPhoto: photo,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _emptyState(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: AppColors.textFaint),
          const SizedBox(height: 12),
          Text(message, style: AppTypography.bodyRegular),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync = ref.watch(searchSourceProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: SizedBox(
          height: 40,
          child: TextField(
            controller: _controller,
            autofocus: _query.isEmpty,
            onChanged: _setQuery,
            onSubmitted: (_) => _syncServerFilters(),
            decoration: InputDecoration(
              hintText: 'Cari foto, kreator, atau gear...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: _clearQuery,
                    ),
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.surfaceBorder),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
            style: AppTypography.bodyRegular,
          ),
        ),
      ),
      body: photosAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error.toString(),
                  style: AppTypography.bodyRegular,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(searchSourceProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (photos) {
          final filteredPhotos = filterSearchPhotos(
            photos: photos,
            query: _query,
            categoryId: _category,
            gear: _gear,
            sort: _sort,
          );
          final creators = filterSearchCreators(
            creators: collectSearchCreators(photos),
            query: _query,
          );

          return Column(
            children: [
              categoriesAsync.when(
                data: _buildFilterBar,
                loading: () => const SizedBox(height: 52),
                error: (_, _) =>
                    _buildFilterBar(const <CategoryModel>[]),
              ),
              _buildSuggestions(),
              _buildTabs(filteredPhotos.length, creators.length),
              const SizedBox(height: 8),
              Expanded(
                child: _buildResults(context, filteredPhotos, creators),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchTabButton extends StatelessWidget {
  final String title;
  final bool isActive;
  final VoidCallback onTap;

  const _SearchTabButton({
    required this.title,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isActive ? AppColors.surfaceBorder : Colors.transparent,
          ),
        ),
        child: Text(
          title,
          style: AppTypography.caption.copyWith(
            color: isActive ? AppColors.primary : AppColors.textMuted,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
