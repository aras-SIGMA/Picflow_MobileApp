import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _TestStorage extends StorageService {
  @override
  Future<String?> getToken() async => 'jwt-token';
}

void main() {
  test('uploadVideo posts to the video endpoint with a video field', () async {
    http.Request? captured;
    final api = ApiService(
      storageService: _TestStorage(),
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'data': {
              'id_photo': 7,
              'title': 'City walk',
              'image_url': 'https://cdn/poster.jpg',
              'media_type': 'video',
              'video_url': 'https://cdn/clip.mp4',
              'duration': '12.34',
            },
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final file = await File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}picflow_test_clip.mp4',
    ).writeAsBytes(const [0, 0, 0, 0, 0x66, 0x74, 0x79, 0x70]);
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    final photo = await PhotoService(apiService: api).uploadVideo(
      videoFile: file,
      title: ' City walk ',
      categoryId: 2,
    );

    final request = captured!;
    expect(request.method, 'POST');
    expect(request.url.path, endsWith('/photos/video'));
    final body = utf8.decode(request.bodyBytes);
    expect(body, contains('name="video"'));
    expect(body, contains('name="title"'));
    expect(body, contains('City walk'));
    expect(photo.isVideo, isTrue);
    expect(photo.videoUrl, 'https://cdn/clip.mp4');
    expect(photo.duration, 12.34);
  });
}
