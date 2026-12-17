import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/critique_model.dart';
import '../providers/auth_provider.dart';
import '../providers/critiques_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_typography.dart';

class CritiqueSection extends ConsumerStatefulWidget {
  final dynamic photoId;
  final bool isPhotoOwner;

  const CritiqueSection({
    super.key,
    required this.photoId,
    this.isPhotoOwner = false,
  });

  @override
  ConsumerState<CritiqueSection> createState() => _CritiqueSectionState();
}

class _CritiqueSectionState extends ConsumerState<CritiqueSection> {
  final _strengthsController = TextEditingController();
  final _improvementsController = TextEditingController();

  int _composition = 4;
  int _lighting = 4;
  int _color = 4;
  int _concept = 4;
  dynamic _editingId;

  @override
  void dispose() {
    _strengthsController.dispose();
    _improvementsController.dispose();
    super.dispose();
  }

  void _fillForm(CritiqueModel critique) {
    setState(() {
      _editingId = critique.idCritique;
      _composition = critique.ratingComposition;
      _lighting = critique.ratingLighting;
      _color = critique.ratingColor;
      _concept = critique.ratingConcept;
      _strengthsController.text = critique.strengths;
      _improvementsController.text = critique.improvements;
    });
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _composition = 4;
      _lighting = 4;
      _color = 4;
      _concept = 4;
      _strengthsController.clear();
      _improvementsController.clear();
    });
  }

  CritiqueDraft _draft() => CritiqueDraft(
    ratingComposition: _composition,
    ratingLighting: _lighting,
    ratingColor: _color,
    ratingConcept: _concept,
    strengths: _strengthsController.text,
    improvements: _improvementsController.text,
  );

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await ref.read(critiquesProvider(widget.photoId).notifier)
        .submit(_draft(), critiqueId: _editingId);
    if (!mounted) return;

    if (success) {
      _resetForm();
      messenger.showSnackBar(
        const SnackBar(content: Text('Kritik berhasil disimpan.')),
      );
    } else {
      final message = ref.read(critiquesProvider(widget.photoId)).errorMessage;
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _confirmDelete(CritiqueModel critique) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus Kritik', style: AppTypography.subheading),
        content: Text(
          'Hapus kritik ini? Tindakan ini tidak dapat dibatalkan.',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(critiquesProvider(widget.photoId).notifier)
        .deleteCritique(critique.idCritique);
    if (!mounted) return;

    if (success) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Kritik berhasil dihapus.')),
      );
    } else {
      final message = ref.read(critiquesProvider(widget.photoId)).errorMessage;
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Widget _buildStars(String label, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
          ...List.generate(5, (index) {
            final rating = index + 1;
            return IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 30,
                minHeight: 30,
              ),
              icon: Icon(
                rating <= value
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: AppColors.warning,
                size: 22,
              ),
              onPressed: () => onChanged(rating),
            );
          }),
          const SizedBox(width: 4),
          Text(
            '$value/5',
            style: AppTypography.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(CritiqueStats stats) {
    final pillars = [
      ('Komposisi', stats.avgComposition),
      ('Pencahayaan', stats.avgLighting),
      ('Warna', stats.avgColor),
      ('Konsep', stats.avgConcept),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Skor rata-rata',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                stats.overallAvg.toStringAsFixed(1),
                style: AppTypography.heading.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${stats.totalCritiques} kritik diterima',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          ...pillars.map(
            (pillar) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      pillar.$1,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (pillar.$2 / 5).clamp(0.0, 1.0).toDouble(),
                      minHeight: 5,
                      backgroundColor: AppColors.surfaceElevated,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 28,
                    child: Text(
                      pillar.$2.toStringAsFixed(1),
                      textAlign: TextAlign.end,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCritiqueCard(
    CritiqueModel critique, {
    required bool canEdit,
    required bool canDelete,
    required bool isAdminModeration,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  critique.user?.username ?? 'Reviewer',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  critique.overallScore.toStringAsFixed(1),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: [
              _ratingChip('Komposisi', critique.ratingComposition),
              _ratingChip('Cahaya', critique.ratingLighting),
              _ratingChip('Warna', critique.ratingColor),
              _ratingChip('Konsep', critique.ratingConcept),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Kekuatan: ${critique.strengths}',
            style: AppTypography.caption.copyWith(color: AppColors.success),
          ),
          const SizedBox(height: 4),
          Text(
            'Perbaikan: ${critique.improvements}',
            style: AppTypography.caption.copyWith(color: AppColors.warning),
          ),
          if (canEdit || canDelete) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                if (canEdit)
                  TextButton.icon(
                    onPressed: () => _fillForm(critique),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Sunting'),
                  ),
                if (canDelete)
                  TextButton.icon(
                    onPressed: () => _confirmDelete(critique),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: AppColors.danger,
                    ),
                    label: Text(
                      isAdminModeration ? 'Hapus (Admin)' : 'Hapus',
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingChip(String label, int value) {
    return Text(
      '$label $value/5',
      style: AppTypography.caption.copyWith(color: AppColors.textMuted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(critiquesProvider(widget.photoId));
    final authState = ref.watch(authProvider);
    final currentUserId = authState.user?.idUser;

    CritiqueModel? myCritique;
    for (final critique in state.critiques) {
      if (critique.isOwner ||
          (currentUserId != null && critique.idUser == currentUserId)) {
        myCritique = critique;
        break;
      }
    }

    final canWrite = authState.isAuthenticated && !widget.isPhotoOwner;
    final showForm =
        canWrite && (myCritique == null || _editingId == myCritique.idCritique);
    final isAdmin = authState.user?.isAdmin == true;
    final canDeleteAny = widget.isPhotoOwner || isAdmin;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.rate_review_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Kritik 4 Pilar',
                style: AppTypography.subheading.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.isLoading && state.critiques.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ),
            )
          else ...[
            _buildStats(state.stats),
            const SizedBox(height: 12),
            if (state.critiques.isEmpty)
              Text(
                'Belum ada kritik. Jadi yang pertama memberikan masukan!',
                style: AppTypography.bodyRegular.copyWith(
                  color: AppColors.textFaint,
                ),
              )
            else
              ...state.critiques.map(
                (critique) => _buildCritiqueCard(
                  critique,
                  canEdit: critique.isOwner,
                  canDelete: critique.isOwner || canDeleteAny,
                  isAdminModeration: isAdmin && !critique.isOwner,
                ),
              ),
          ],
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.errorMessage!,
                style: AppTypography.caption.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 8),
          if (widget.isPhotoOwner)
            Text(
              'Anda tidak dapat memberikan kritik pada karya sendiri.',
              style: AppTypography.caption.copyWith(color: AppColors.textFaint),
            )
          else if (!authState.isAuthenticated)
            Text(
              'Masuk untuk memberikan kritik.',
              style: AppTypography.caption.copyWith(color: AppColors.textFaint),
            )
          else if (myCritique != null && !showForm)
            OutlinedButton.icon(
              onPressed: () => _fillForm(myCritique!),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Sunting kritik saya'),
            )
          else if (showForm)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editingId == null ? 'Tulis kritik baru' : 'Sunting kritik',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _buildStars('Komposisi', _composition,
                    (value) => setState(() => _composition = value)),
                _buildStars('Pencahayaan', _lighting,
                    (value) => setState(() => _lighting = value)),
                _buildStars('Warna', _color,
                    (value) => setState(() => _color = value)),
                _buildStars('Konsep/Cerita', _concept,
                    (value) => setState(() => _concept = value)),
                TextField(
                  controller: _strengthsController,
                  enabled: !state.isSubmitting,
                  maxLength: 2000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Poin kekuatan',
                    border: OutlineInputBorder(),
                  ),
                  style: AppTypography.bodyRegular,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _improvementsController,
                  enabled: !state.isSubmitting,
                  maxLength: 2000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Saran perbaikan',
                    border: OutlineInputBorder(),
                  ),
                  style: AppTypography.bodyRegular,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: state.isSubmitting ? null : _submit,
                      icon: state.isSubmitting
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 16),
                      label: Text(
                        _editingId == null ? 'Kirim Kritik' : 'Simpan Perubahan',
                      ),
                    ),
                    if (_editingId != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _resetForm,
                        child: const Text('Batal'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
