import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/critique_model.dart';
import '../services/api_exception.dart';
import '../services/photo_service.dart';

class CritiquesState {
  final List<CritiqueModel> critiques;
  final CritiqueStats stats;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  const CritiquesState({
    this.critiques = const [],
    this.stats = const CritiqueStats(),
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  CritiquesState copyWith({
    List<CritiqueModel>? critiques,
    CritiqueStats? stats,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CritiquesState(
      critiques: critiques ?? this.critiques,
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final critiquesProvider = StateNotifierProvider.family
    .autoDispose<CritiquesNotifier, CritiquesState, dynamic>((
  ref,
  photoId,
) {
  final photoService = ref.watch(photoServiceProvider);
  return CritiquesNotifier(photoService: photoService, photoId: photoId);
});

class CritiquesNotifier extends StateNotifier<CritiquesState> {
  final PhotoService photoService;
  final dynamic photoId;

  CritiquesNotifier({required this.photoService, required this.photoId})
    : super(const CritiquesState()) {
    fetchCritiques();
  }

  Future<void> fetchCritiques() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await photoService.getCritiques(photoId);
      final rawCritiques = result['critiques'] as List<dynamic>? ?? const [];
      final critiques = rawCritiques
          .map((item) => item as CritiqueModel)
          .toList();
      state = state.copyWith(
        critiques: critiques,
        stats: (result['stats'] as CritiqueStats?) ?? const CritiqueStats(),
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat kritik. Silakan coba lagi.',
      );
    }
  }

  Future<bool> submit(
    CritiqueDraft draft, {
    dynamic critiqueId,
  }) async {
    final validationError = draft.validate();
    if (validationError != null) {
      state = state.copyWith(errorMessage: validationError);
      return false;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      if (critiqueId == null) {
        await photoService.addCritique(photoId, draft);
      } else {
        await photoService.updateCritique(photoId, critiqueId, draft);
      }
      await fetchCritiques();
      state = state.copyWith(isSubmitting: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menyimpan kritik. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> deleteCritique(dynamic critiqueId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await photoService.deleteCritique(photoId, critiqueId);
      await fetchCritiques();
      state = state.copyWith(isSubmitting: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menghapus kritik. Silakan coba lagi.',
      );
      return false;
    }
  }
}
