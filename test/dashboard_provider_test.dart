import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/dashboard_model.dart';
import 'package:picflow_mobile/providers/dashboard_provider.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';
import 'package:picflow_mobile/services/user_service.dart';

const _payload = {
  'period': '7d',
  'profile': {
    'id_user': 'u1',
    'username': 'alpha',
    'email': '',
    'role': 'user',
  },
  'summary': {
    'total_posts': 4,
    'total_likes': 10,
    'total_comments': 3,
    'followers_count': 5,
    'following_count': 2,
    'total_critiques': 2,
    'overall_critique_score': 4.2,
  },
  'critique_pillars': {
    'composition': 4.0,
    'lighting': 3.5,
    'color': 5.0,
    'concept': 4.5,
    'total_reviews': 2,
  },
  'top_photos': [
    {
      'id_photo': 'p1',
      'title': 'Morning Light',
      'image_url': '/uploads/shot.jpg',
      'likes_count': 6,
      'comments_count': 2,
    },
  ],
  'recent_critiques': [
    {
      'id_critique': 'c1',
      'overall_score': 4.5,
      'strengths': 'Great composition',
      'improvements': 'Try warmer tone',
      'reviewer': {'username': 'beta'},
    },
  ],
  'timeline': [
    {
      'date': '2026-01-01',
      'likes': 2,
      'followers': 1,
      'comments': 1,
      'critiques': 0,
      'posts': 1,
      'total_engagement': 4,
    },
  ],
};

class _FakeUserService extends UserService {
  _FakeUserService()
    : super(apiService: ApiService(storageService: StorageService()));

  String? calledPeriod;

  @override
  Future<DashboardModel> getDashboard({String period = '30d'}) async {
    calledPeriod = period;
    return DashboardModel.fromJson(_payload);
  }
}

void main() {
  test('dashboard model parses backend payload', () {
    final dashboard = DashboardModel.fromJson(_payload);

    expect(dashboard.period, '7d');
    expect(dashboard.profile!.username, 'alpha');
    expect(dashboard.summary.totalLikes, 10);
    expect(dashboard.summary.overallCritiqueScore, 4.2);
    expect(dashboard.critiquePillars.composition, 4.0);
    expect(dashboard.topPhotos.single.title, 'Morning Light');
    expect(dashboard.recentCritiques.single.reviewerName, 'beta');
    expect(dashboard.timeline.single.totalEngagement, 4);
  });

  test('dashboard provider forwards selected period', () async {
    final service = _FakeUserService();
    final container = ProviderContainer(
      overrides: [userServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    final dashboard = await container.read(dashboardProvider('7d').future);

    expect(service.calledPeriod, '7d');
    expect(dashboard.summary.totalPosts, 4);
  });
}
