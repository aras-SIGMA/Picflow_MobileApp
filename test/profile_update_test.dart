import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:picflow_mobile/models/user_model.dart';
import 'package:picflow_mobile/providers/auth_provider.dart';
import 'package:picflow_mobile/services/api_exception.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/auth_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';
import 'package:picflow_mobile/utils/profile_validation.dart';

class _FakeStorage extends StorageService {
  @override
  Future<String?> getToken() async => 'jwt-token';
}

class _StubAuthService extends AuthService {
  _StubAuthService({required super.apiService, required super.storageService});

  @override
  Future<UserModel> updateProfile({
    String? fullName,
    String? bio,
    String? username,
  }) async => UserModel(
    idUser: 'u1',
    username: username ?? 'lens',
    email: 'lens@picflow.studio',
    role: 'user',
    fullName: fullName,
    bio: bio,
  );
}

void main() {
  test('updateProfile sends only provided fields and parses the user', () async {
    http.Request? captured;
    final api = ApiService(
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'id_user': 'u1',
              'username': 'lens',
              'email': 'lens@picflow.studio',
              'full_name': 'Lens Master',
              'bio': 'Street shooter',
              'role': 'user',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      storageService: _FakeStorage(),
    );
    final service = AuthService(
      apiService: api,
      storageService: _FakeStorage(),
    );

    final user = await service.updateProfile(
      fullName: 'Lens Master',
      bio: 'Street shooter',
    );

    expect(user.fullName, 'Lens Master');
    expect(captured!.method, 'PUT');
    expect(captured!.url.path, endsWith('/auth/profile'));
    expect(captured!.body, isNot(contains('username')));
    expect(captured!.body, contains('Lens Master'));
  });

  test('avatar upload rejects unsupported formats before a request', () async {
    final api = ApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
      storageService: _FakeStorage(),
    );
    final service = AuthService(
      apiService: api,
      storageService: _FakeStorage(),
    );

    expect(
      () => service.uploadProfilePicture(XFile('avatar.txt')),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Only image files are allowed'),
        ),
      ),
    );
  });

  test('profile validation mirrors backend rules', () {
    expect(ProfileValidation.validateUsername('Lens_1'), isNull);
    expect(ProfileValidation.validateUsername('ab'), isNotNull);
    expect(ProfileValidation.validateUsername('bad name'), isNotNull);
    expect(ProfileValidation.validateBio('a' * 501), isNotNull);
    expect(ProfileValidation.validateFullName('a' * 101), isNotNull);
  });

  test('auth notifier applies profile edits to current user', () async {
    final api = ApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
      storageService: _FakeStorage(),
    );
    final service = _StubAuthService(
      apiService: api,
      storageService: _FakeStorage(),
    );
    final notifier = AuthNotifier(service);
    await Future<void>.delayed(Duration.zero);
    addTearDown(notifier.dispose);

    final success = await notifier.updateProfile(
      fullName: 'Lens Master',
      username: 'NewLens',
    );

    expect(success, isTrue);
    expect(notifier.state.user?.fullName, 'Lens Master');
    expect(notifier.state.user?.username, 'NewLens');
  });
}
