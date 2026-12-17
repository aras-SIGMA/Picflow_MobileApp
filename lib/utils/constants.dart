/// Network and API constants for PicFlow Mobile.
/// Defaults to the local Express backend over USB reverse proxy
/// (`adb reverse tcp:8000 tcp:8000`). Override at build/run time with
/// `--dart-define=PICFLOW_API_BASE_URL=...` and
/// `--dart-define=PICFLOW_FILE_BASE_URL=...`.
class AppConstants {
  AppConstants._();

  static const String baseUrl = String.fromEnvironment(
    'PICFLOW_API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );
  static const String fileBaseUrl = String.fromEnvironment(
    'PICFLOW_FILE_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  // Auth endpoints
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String profile = '/auth/profile';
  static const String authLogout = '/auth/logout';
  static const String authRefresh = '/auth/refresh';
  static const String authProfilePicture = '/auth/profile-picture';

  static const String photosVideo = '/photos/video';

  // Category endpoints
  static const String categories = '/categories';
  static String category(dynamic id) => '/categories/$id';

  // Realtime endpoint
  static const String realtimeStream = '/realtime/stream';

  // Photo endpoints
  static const String photos = '/photos';
  static String photoDetail(dynamic id) => '/photos/$id';
  static String photoLike(dynamic id) => '/photos/$id/like';
  static String photoComments(dynamic id) => '/photos/$id/comments';
  static String photoComment(dynamic photoId, dynamic commentId) =>
      '/photos/$photoId/comments/$commentId';
  static String photoCritiques(dynamic id) => '/photos/$id/critiques';
  static String photoCritique(dynamic photoId, dynamic critiqueId) =>
      '/photos/$photoId/critiques/$critiqueId';

  // User endpoints
  static String userProfile(dynamic idOrUsername) => '/users/$idOrUsername';
  static String userFollowStatus(String id) => '/users/$id/follow-status';
  static String userFollow(String id) => '/users/$id/follow';
  static const String dashboard = '/users/dashboard';

  /// Resolves relative image paths (e.g., `/uploads/xyz.jpg`) into full URLs.
  static String resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$fileBaseUrl$cleanPath';
  }
}
