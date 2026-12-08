import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_notification.dart';
import '../services/realtime_service.dart';
import 'auth_provider.dart';

enum NotificationsStatus { idle, connecting, connected, error }

class NotificationsState {
  final List<AppNotification> items;
  final NotificationsStatus status;
  final String? errorMessage;

  const NotificationsState({
    this.items = const [],
    this.status = NotificationsStatus.idle,
    this.errorMessage,
  });

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationsState copyWith({
    List<AppNotification>? items,
    NotificationsStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final service = ref.watch(realtimeServiceProvider);
  final notifier = NotificationsNotifier(service);

  ref.listen<AuthState>(authProvider, (_, next) {
    if (next.isAuthenticated) {
      notifier.connect();
    } else {
      notifier.disconnect();
    }
  }, fireImmediately: true);

  return notifier;
});

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final RealtimeService service;
  StreamSubscription<RealtimeEvent>? _subscription;

  NotificationsNotifier(this.service) : super(const NotificationsState());

  void connect() {
    if (_subscription != null) return;
    state = state.copyWith(
      status: NotificationsStatus.connecting,
      clearError: true,
    );
    _subscription = service.subscribe().listen(
      (event) {
        if (event.notification != null) {
          final items = [
            event.notification!,
            ...state.items,
          ].take(50).toList();
          state = state.copyWith(
            items: items,
            status: NotificationsStatus.connected,
            clearError: true,
          );
          return;
        }
        state = state.copyWith(
          status: _statusFor(event.status),
          errorMessage: event.message,
          clearError: event.message == null,
        );
      },
      onError: (_) {
        state = state.copyWith(
          status: NotificationsStatus.error,
          errorMessage: 'Gagal terhubung ke notifikasi langsung.',
        );
      },
    );
  }

  void disconnect() {
    _subscription?.cancel();
    _subscription = null;
    state = const NotificationsState();
  }

  void markAllRead() {
    state = state.copyWith(
      items: state.items.map((item) => item.markRead()).toList(),
    );
  }

  void clear() {
    state = state.copyWith(items: const []);
  }

  NotificationsStatus _statusFor(RealtimeStatus status) => switch (status) {
    RealtimeStatus.connecting => NotificationsStatus.connecting,
    RealtimeStatus.connected => NotificationsStatus.connected,
    RealtimeStatus.error => NotificationsStatus.error,
    RealtimeStatus.idle => NotificationsStatus.idle,
  };

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
