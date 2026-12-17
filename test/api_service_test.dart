import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:picflow_mobile/services/api_exception.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _TestStorage extends StorageService {
  @override
  Future<String?> getToken() async => 'expired-token';
}

http.Response _json(int status, Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('401 triggers one refresh and one retry', () async {
    final paths = <String>[];
    final api = ApiService(
      storageService: _TestStorage(),
      client: MockClient((request) async {
        paths.add(request.url.path);
        if (paths.length == 1) {
          return _json(401, {'message': 'Invalid or expired token'});
        }
        if (paths.length == 2) {
          return _json(200, {'message': 'Session refreshed'});
        }
        return _json(200, {'data': [{'id': 'p1'}]});
      }),
    );

    final result = await api.get('/photos');

    expect(
      paths,
      [endsWith('/photos'), endsWith('/auth/refresh'), endsWith('/photos')],
    );
    expect(result['data'].first['id'], 'p1');
  });

  test('failed refresh returns the original error without a retry', () async {
    final paths = <String>[];
    final api = ApiService(
      storageService: _TestStorage(),
      client: MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/auth/refresh')) {
          return _json(401, {'message': 'No session'});
        }
        return _json(401, {'message': 'Invalid or expired token'});
      }),
    );

    await expectLater(
      api.get('/photos'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Invalid or expired token',
        ),
      ),
    );
    expect(paths, hasLength(2));
  });

  test('auth endpoints never trigger a refresh', () async {
    final paths = <String>[];
    final api = ApiService(
      storageService: _TestStorage(),
      client: MockClient((request) async {
        paths.add(request.url.path);
        return _json(401, {'message': 'Invalid credentials'});
      }),
    );

    await expectLater(
      api.post('/auth/login', body: {}, auth: true),
      throwsA(isA<ApiException>()),
    );

    expect(paths, hasLength(1));
    expect(paths.single, endsWith('/auth/login'));
  });

  test('concurrent 401s share a single refresh request', () async {
    final paths = <String>[];
    final api = ApiService(
      storageService: _TestStorage(),
      client: MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/auth/refresh')) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _json(200, {'message': 'Session refreshed'});
        }
        if (paths.where((p) => p.endsWith('/auth/refresh')).isEmpty &&
            paths.length <= 2) {
          return _json(401, {'message': 'Invalid or expired token'});
        }
        return _json(200, {'data': const []});
      }),
    );

    await Future.wait([api.get('/photos'), api.get('/users/dashboard')]);

    expect(paths.where((p) => p.endsWith('/auth/refresh')), hasLength(1));
    expect(
      paths.where((p) => p.endsWith('/photos') || p.endsWith('/users/dashboard')),
      hasLength(4),
    );
  });
}
