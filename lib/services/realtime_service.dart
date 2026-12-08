import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/app_notification.dart';
import '../utils/constants.dart';
import 'api_exception.dart';
import 'storage_service.dart';

enum RealtimeStatus { idle, connecting, connected, error }

/// Either a connection state change or a parsed activity notification.
class RealtimeEvent {
  final RealtimeStatus status;
  final AppNotification? notification;
  final String? message;

  const RealtimeEvent._({
    required this.status,
    this.notification,
    this.message,
  });

  factory RealtimeEvent.status(RealtimeStatus status, {String? message}) =>
      RealtimeEvent._(status: status, message: message);

  factory RealtimeEvent.notification(AppNotification notification) =>
      RealtimeEvent._(
        status: RealtimeStatus.connected,
        notification: notification,
      );
}

/// Raised when the stream cannot authenticate; reconnecting would not help.
class RealtimeAuthException implements Exception {
  final String message;

  RealtimeAuthException(this.message);

  @override
  String toString() => message;
}

final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final storageService = ref.watch(storageServiceProvider);
  return RealtimeService(storageService: storageService);
});

/// Minimal Server-Sent Events client for `GET /api/realtime/stream`.
///
/// Uses a Bearer header because the JWT lives in secure storage, not a cookie.
/// Reconnects with a fixed delay after transient failures and stops on 401/403.
class RealtimeService {
  final StorageService storageService;
  final http.Client _client;
  final Duration reconnectDelay;

  RealtimeService({
    required this.storageService,
    http.Client? client,
    this.reconnectDelay = const Duration(seconds: 3),
  }) : _client = client ?? http.Client();

  Uri get _streamUri {
    final cleanBase = AppConstants.baseUrl.endsWith('/')
        ? AppConstants.baseUrl.substring(0, AppConstants.baseUrl.length - 1)
        : AppConstants.baseUrl;
    return Uri.parse('$cleanBase${AppConstants.realtimeStream}');
  }

  Stream<RealtimeEvent> subscribe() async* {
    while (true) {
      yield RealtimeEvent.status(RealtimeStatus.connecting);
      try {
        final token = await storageService.getToken();
        if (token == null || token.isEmpty) {
          throw RealtimeAuthException('Sesi berakhir. Silakan masuk kembali.');
        }

        final request = http.Request('GET', _streamUri)
          ..headers.addAll({
            'Accept': 'text/event-stream',
            'Cache-Control': 'no-cache',
            'Authorization': 'Bearer $token',
          });
        final response = await _client.send(request);

        if (response.statusCode == 401 || response.statusCode == 403) {
          await response.stream.drain<void>();
          throw RealtimeAuthException(
            'Sesi berakhir. Silakan masuk kembali.',
          );
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          await response.stream.drain<void>();
          throw ApiException(
            message: 'Gagal terhubung (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        yield RealtimeEvent.status(RealtimeStatus.connected);
        final lines = response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter());
        await for (final event in parseSse(lines)) {
          yield event;
        }
      } on RealtimeAuthException catch (e) {
        yield RealtimeEvent.status(
          RealtimeStatus.error,
          message: e.message,
        );
        return;
      } catch (e) {
        yield RealtimeEvent.status(
          RealtimeStatus.error,
          message: e is ApiException
              ? e.toString()
              : 'Koneksi terputus. Menghubungkan kembali...',
        );
      }

      await Future<void>.delayed(reconnectDelay);
    }
  }
}

/// Converts raw SSE lines into typed events.
///
/// Keeps `: keepalive` comments and `id:`/`retry:` fields out of the payload,
/// ignores handshake frames and malformed JSON, and resets `event:` after
/// each blank-line dispatch.
Stream<RealtimeEvent> parseSse(Stream<String> lines) async* {
  String? eventName;
  final data = StringBuffer();

  await for (final line in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty) {
        final raw = data.toString();
        data.clear();
        final name = eventName ?? 'message';
        eventName = null;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map<String, dynamic>) continue;
          if (name == 'message' && decoded['event'] == 'connected') continue;
          final notification = AppNotification.fromEvent(name, decoded);
          if (notification.kind == NotificationKind.unknown) continue;
          yield RealtimeEvent.notification(notification);
        } catch (_) {
          // Ignore malformed frames; the stream continues.
        }
      }
      continue;
    }

    if (line.startsWith(':')) continue;
    if (line.startsWith('event:')) {
      eventName = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      if (data.isNotEmpty) data.write('\n');
      data.write(line.substring(5).trimLeft());
    }
  }
}
