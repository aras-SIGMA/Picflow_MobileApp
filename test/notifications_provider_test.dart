import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/app_notification.dart';
import 'package:picflow_mobile/providers/notifications_provider.dart';
import 'package:picflow_mobile/services/realtime_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';

class _FakeRealtimeService extends RealtimeService {
  _FakeRealtimeService()
    : super(storageService: StorageService(), reconnectDelay: Duration.zero);

  final controller = StreamController<RealtimeEvent>.broadcast();

  @override
  Stream<RealtimeEvent> subscribe() => controller.stream;
}

AppNotification _notification({required String id}) => AppNotification(
  id: id,
  event: 'photo:liked',
  kind: NotificationKind.like,
  targetId: 'p1',
  actorName: 'lens',
  likesCount: 3,
  timestamp: DateTime(2026, 1, 1),
);

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 1));

void main() {
  test('notifier tracks live events, unread count, read state, and clear',
      () async {
    final service = _FakeRealtimeService();
    final notifier = NotificationsNotifier(service);
    addTearDown(notifier.dispose);

    notifier.connect();
    expect(notifier.state.status, NotificationsStatus.connecting);

    service.controller.add(RealtimeEvent.status(RealtimeStatus.connected));
    await _flush();
    expect(notifier.state.status, NotificationsStatus.connected);

    service.controller.add(RealtimeEvent.notification(_notification(id: 'n1')));
    service.controller.add(RealtimeEvent.notification(_notification(id: 'n2')));
    await _flush();
    expect(notifier.state.items, hasLength(2));
    expect(notifier.state.unreadCount, 2);

    notifier.markAllRead();
    expect(notifier.state.unreadCount, 0);

    service.controller.add(RealtimeEvent.notification(_notification(id: 'n3')));
    await _flush();
    expect(notifier.state.unreadCount, 1);

    notifier.clear();
    expect(notifier.state.items, isEmpty);
    expect(notifier.state.unreadCount, 0);
  });

  test('notifier surfaces stream errors and disconnect resets state', () async {
    final service = _FakeRealtimeService();
    final notifier = NotificationsNotifier(service);
    addTearDown(notifier.dispose);

    notifier.connect();
    service.controller.add(
      RealtimeEvent.status(
        RealtimeStatus.error,
        message: 'Sesi berakhir.',
      ),
    );
    await _flush();

    expect(notifier.state.status, NotificationsStatus.error);
    expect(notifier.state.errorMessage, 'Sesi berakhir.');

    notifier.disconnect();
    expect(notifier.state.status, NotificationsStatus.idle);
    expect(notifier.state.errorMessage, isNull);
  });
}
