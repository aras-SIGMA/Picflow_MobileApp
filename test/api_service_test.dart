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
}
