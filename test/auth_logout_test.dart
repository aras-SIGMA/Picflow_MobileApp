import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:picflow_mobile/models/user_model.dart';
import 'package:picflow_mobile/providers/auth_provider.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/auth_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _FakeStorage extends StorageService {
  String? token = 'jwt-token';

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> deleteToken() async => token = null;
}

class _StubAuthService extends AuthService {
  _StubAuthService({required super.apiService, required super.storageService});

  int logoutCalls = 0;

  @override
  Future<UserModel> getMe() async => const UserModel(
    idUser: 'u1',
    username: 'lens',
    email: 'lens@picflow.studio',
    role: 'user',
  );

  @override
  Future<void> logout() async {
    logoutCalls++;
    await super.logout();
  }
}

http.Response _responseFor(http.Request request) {
  if (request.url.path.endsWith('/auth/me')) {
    return http.Response(
      jsonEncode({
        'id_user': 'u1',
        'username': 'lens',
        'email': 'lens@picflow.studio',
        'role': 'user',
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  return http.Response(
    jsonEncode({'message': 'Logged out'}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test('logout calls server endpoint then clears the session', () async {
    final storage = _FakeStorage();
    final requests = <http.Request>[];
    final api = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        return _responseFor(request);
      }),
      storageService: storage,
    );
    final service = _StubAuthService(
      apiService: api,
      storageService: storage,
    );

    final notifier = AuthNotifier(service);
    await Future<void>.delayed(Duration.zero);
    expect(notifier.state.isAuthenticated, isTrue);

    await notifier.logout();

    expect(service.logoutCalls, 1);
    expect(
      requests.map((request) => request.url.path),
      contains(endsWith('/auth/logout')),
    );
    expect(storage.token, isNull);
    expect(notifier.state.status, AuthStatus.unauthenticated);
    expect(notifier.state.user, isNull);
  });

  test('local token is cleared even when server logout fails', () async {
    final storage = _FakeStorage();
    final api = ApiService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Internal server error'}),
          500,
          headers: {'content-type': 'application/json'},
        ),
      ),
      storageService: storage,
    );
    final service = AuthService(apiService: api, storageService: storage);

    await service.logout();

    expect(storage.token, isNull);
  });
}
