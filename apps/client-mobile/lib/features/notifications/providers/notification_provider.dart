import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/notification_models.dart';

// ── Badge count — exposé à la bottom nav ────────────────────────────
// Provider autonome — fetch le count dès qu'il est watch(é),
// indépendamment de l'ouverture de NotificationsScreen.
// Utilisé par _NotificationBell et la bottom nav.
final unreadCountProvider = StateProvider<int>((ref) => 0);

// Provider de fetch automatique — à watch dans HomeScreen pour
// déclencher le chargement du count dès le démarrage
final unreadCountFetchProvider = FutureProvider.autoDispose<void>((ref) async {
  final client = ref.read(dioClientProvider);
  try {
    final res   = await client.dio.get(ApiEndpoints.notificationsUnreadCount);
    final count = res.data['data'] as int? ?? 0;
    ref.read(unreadCountProvider.notifier).state = count;
  } catch (_) {
    // Silencieux — pas de token ou réseau indisponible
  }
});

// États
sealed class NotificationsState { const NotificationsState(); }
class NotificationsInitial extends NotificationsState { const NotificationsInitial(); }
class NotificationsLoading extends NotificationsState { const NotificationsLoading(); }
class NotificationsLoaded  extends NotificationsState {
  final List<AppNotification> items;
  final bool hasMore;
  const NotificationsLoaded(this.items, {this.hasMore = false});
}
class NotificationsError extends NotificationsState {
  final String message;
  const NotificationsError(this.message);
}

// Provider
final notificationsProvider =
StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier(ref.read(dioClientProvider), ref);
});

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final DioClient _client;
  final Ref       _ref;
  int _page = 0;

  NotificationsNotifier(this._client, this._ref)
      : super(const NotificationsInitial()) {
    fetch();
    _fetchUnreadCount();
  }

  Future<void> fetch({bool refresh = false}) async {
    if (refresh) _page = 0;
    if (_page == 0) state = const NotificationsLoading();

    try {
      final res = await _client.dio.get(
        ApiEndpoints.notifications,
        queryParameters: {'page': _page, 'size': 20},
      );
      final body    = res.data['data'] as Map<String, dynamic>;
      final content = (body['content'] as List)
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      final hasMore = !(body['last'] as bool? ?? true);

      final existing = (state is NotificationsLoaded && !refresh)
          ? (state as NotificationsLoaded).items
          : <AppNotification>[];

      state = NotificationsLoaded([...existing, ...content],
          hasMore: hasMore);
      _page++;
    } catch (_) {
      state = const NotificationsError(
          'Impossible de charger les notifications.');
    }
  }

  Future<void> _fetchUnreadCount() async {
    try {
      final res   = await _client.dio.get(
          ApiEndpoints.notificationsUnreadCount);
      final count = res.data['data'] as int? ?? 0;
      _ref.read(unreadCountProvider.notifier).state = count;
    } catch (_) {}
  }

  Future<void> markRead(String id) async {
    try {
      await _client.dio.patch(ApiEndpoints.markNotificationRead(id));
      // Mise à jour optimiste locale
      if (state is NotificationsLoaded) {
        final updated = (state as NotificationsLoaded).items.map((n) =>
        n.id == id ? n.copyWith(isRead: true) : n).toList();
        state = NotificationsLoaded(updated,
            hasMore: (state as NotificationsLoaded).hasMore);
        // Décrémenter le badge
        final count = _ref.read(unreadCountProvider);
        if (count > 0) {
          _ref.read(unreadCountProvider.notifier).state = count - 1;
        }
      }
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    try {
      await _client.dio.patch(ApiEndpoints.markAllRead);
      if (state is NotificationsLoaded) {
        final updated = (state as NotificationsLoaded).items
            .map((n) => n.copyWith(isRead: true))
            .toList();
        state = NotificationsLoaded(updated,
            hasMore: (state as NotificationsLoaded).hasMore);
        _ref.read(unreadCountProvider.notifier).state = 0;
      }
    } catch (_) {}
  }
}