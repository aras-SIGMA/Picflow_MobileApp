import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:picflow_mobile/models/app_notification.dart';
import 'package:picflow_mobile/services/realtime_service.dart';

void main() {
  test('parses event frames and ignores handshake, keepalive, and bad JSON',
      () async {
    final controller = StreamController<String>();
    final parsed = parseSse(controller.stream).toList();

    controller.add(': keepalive');
    controller.add('data: {"event":"connected","timestamp":1}');
    controller.add('');
    controller.add('event: photo:liked');
    controller.add(
      'data: {"photo_id":"p1","user_id":"u2","is_liked":true,'
      '"likes_count":7,"timestamp":1700000000000}',
    );
    controller.add('');
    controller.add('event: photo:liked');
    controller.add('data: {not json}');
    controller.add('');
    await controller.close();

    final events = await parsed;
    expect(events, hasLength(1));
    final notification = events.single.notification!;
    expect(events.single.status, RealtimeStatus.connected);
    expect(notification.kind, NotificationKind.like);
    expect(notification.targetId, 'p1');
    expect(notification.actorId, 'u2');
    expect(notification.likesCount, 7);
    expect(notification.isLiked, isTrue);
    expect(notification.isRead, isFalse);
  });

  test('parses nested comment payload and resets event name per frame',
      () async {
    final controller = StreamController<String>();
    final parsed = parseSse(controller.stream).toList();

    controller.add('event: comment:added');
    controller.add(
      'data: {"photo_id":"p2","comments_count":4,"comment":{"id_comment":"c1",'
      '"id_user":"u3","content":"Great shot","user":{"username":"lens","avatar_url":"a.png"}},'
      '"timestamp":1700000001000}',
    );
    controller.add('');
    controller.add('event: comment:deleted');
    controller.add(
      'data: {"photo_id":"p2","comment_id":"c1","comments_count":3,'
      '"timestamp":1700000002000}',
    );
    controller.add('');
    await controller.close();

    final events = await parsed;
    expect(events, hasLength(2));
    expect(events.first.notification!.kind, NotificationKind.commentAdded);
    expect(events.first.notification!.actorName, 'lens');
    expect(events.first.notification!.content, 'Great shot');
    expect(events.first.notification!.commentsCount, 4);
    expect(events.last.notification!.kind, NotificationKind.commentDeleted);
  });
}
