import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/critique_model.dart';
import 'package:picflow_mobile/providers/critiques_provider.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _FakeCritiqueService extends PhotoService {
  _FakeCritiqueService()
    : super(apiService: ApiService(storageService: StorageService()));

  final List<CritiqueModel> stored = [];
  int addCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<Map<String, dynamic>> getCritiques(dynamic photoId) async {
    final List<CritiqueModel> critiques = List.unmodifiable(stored);
    return {
      'critiques': critiques,
      'stats': CritiqueStats(totalCritiques: stored.length, overallAvg: 4),
    };
  }

  @override
  Future<CritiqueModel> addCritique(
    dynamic photoId,
    CritiqueDraft draft,
  ) async {
    addCalls++;
    final critique = CritiqueModel(
      idCritique: 'c1',
      idPhoto: photoId.toString(),
      idUser: 'u2',
      ratingComposition: draft.ratingComposition,
      ratingLighting: draft.ratingLighting,
      ratingColor: draft.ratingColor,
      ratingConcept: draft.ratingConcept,
      overallScore: 4,
      strengths: draft.strengths,
      improvements: draft.improvements,
      isOwner: true,
    );
    stored.add(critique);
    return critique;
  }

  @override
  Future<CritiqueModel> updateCritique(
    dynamic photoId,
    dynamic critiqueId,
    CritiqueDraft draft,
  ) async {
    updateCalls++;
    final index = stored.indexWhere((item) => item.idCritique == critiqueId);
    final updated = CritiqueModel(
      idCritique: critiqueId.toString(),
      idPhoto: photoId.toString(),
      idUser: 'u2',
      ratingComposition: draft.ratingComposition,
      ratingLighting: draft.ratingLighting,
      ratingColor: draft.ratingColor,
      ratingConcept: draft.ratingConcept,
      overallScore: 4,
      strengths: draft.strengths,
      improvements: draft.improvements,
      isOwner: true,
    );
    stored[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteCritique(dynamic photoId, dynamic critiqueId) async {
    deleteCalls++;
    stored.removeWhere((item) => item.idCritique == critiqueId);
  }
}

void main() {
  test('critique submit, edit, delete, and validation', () async {
    final service = _FakeCritiqueService();
    final container = ProviderContainer(
      overrides: [photoServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(critiquesProvider('p1').notifier);
    await notifier.fetchCritiques();

    final added = await notifier.submit(
      const CritiqueDraft(
        strengths: 'Komposisi kuat',
        improvements: 'Cahaya bisa lebih hangat',
      ),
    );
    expect(added, isTrue);
    expect(service.addCalls, 1);
    expect(container.read(critiquesProvider('p1')).critiques, hasLength(1));
    expect(container.read(critiquesProvider('p1')).stats.totalCritiques, 1);

    final edited = await notifier.submit(
      const CritiqueDraft(
        ratingComposition: 5,
        strengths: 'Komposisi sangat kuat',
        improvements: 'Coba warna lebih berani',
      ),
      critiqueId: 'c1',
    );
    expect(edited, isTrue);
    expect(service.updateCalls, 1);
    expect(
      container.read(critiquesProvider('p1')).critiques.single.strengths,
      'Komposisi sangat kuat',
    );

    final deleted = await notifier.deleteCritique('c1');
    expect(deleted, isTrue);
    expect(service.deleteCalls, 1);
    expect(container.read(critiquesProvider('p1')).critiques, isEmpty);

    final invalid = await notifier.submit(
      const CritiqueDraft(strengths: 'a', improvements: 'b'),
    );
    expect(invalid, isFalse);
    expect(
      container.read(critiquesProvider('p1')).errorMessage,
      'Poin kekuatan minimal 3 karakter.',
    );
  });
}
