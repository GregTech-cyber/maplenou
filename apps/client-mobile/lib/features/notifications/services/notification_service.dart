import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';

// Handler background (top-level obligatoire)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase est déjà initialisé via main.dart
  // On peut logger ou traiter silencieusement ici
}

// Canal Android
const _androidChannel = AndroidNotificationChannel(
  'mkn_high_importance',
  'Maplenou',
  description: 'Notifications commandes et paiements',
  importance:  Importance.high,
  playSound:   true,
);

// Provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.read(dioClientProvider));
});

class NotificationService {
  final DioClient _client;
  final _fcm   = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();

  // Callback pour la navigation (sera défini dans main.dart)
  static void Function(String route, Map<String, String>? extras)? onNotificationTap;

  NotificationService(this._client);

  // ── Initialisation (appelée dans main.dart après Firebase.init) ──
  Future<void> init() async {
    // 1. Demander la permission
    await _fcm.requestPermission(
      alert:      true,
      badge:      true,
      sound:      true,
      provisional: false,
    );

    // 2. Configurer le canal Android
    await _local
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);

    // 3. Initialiser flutter_local_notifications avec gestion du clic
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS:     DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );

    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        // ✅ Quand l'utilisateur clique sur une notification locale
        _handleNavigationFromPayload(details.payload);
      },
    );

    // 4. Handler background
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 5. Foreground — afficher une notification locale + gérer le clic
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) { // ← retire la vérif android
        _local.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _androidChannel.id,
              _androidChannel.name,
              channelDescription: _androidChannel.description,
              icon: '@mipmap/ic_launcher',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          payload: _serializePayload(message.data),
        );
      }
    });

    // 6. Gestion du clic quand l'app est en arrière-plan ou fermée
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNavigationFromPayload(_serializePayload(message.data));
    });

    // 7. Gestion du clic quand l'app est complètement fermée
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNavigationFromPayload(_serializePayload(initialMessage.data));
    }

    // 8. Envoyer le token FCM au backend
    final token = await _fcm.getToken();
    if (token != null) await _uploadToken(token);

    // 9. Mettre à jour le token si renouvelé
    _fcm.onTokenRefresh.listen(_uploadToken);
  }

  // ── Navigation intelligente selon le type de notification ─────────
  void _handleNavigationFromPayload(String? payload) {
    if (payload == null) return;

    final Map<String, String> data = _deserializePayload(payload);
    final entityType = data['entityType'];
    final notificationType = data['notificationType'];
    final entityId         = data['entityId'];

    // 🔥 Redirection vers le dashboard vendeur
    if (entityType == 'SHOP' &&
        (notificationType == 'SHOP_APPROVED' ||
            notificationType == 'SHOP_SUSPENDED' ||
            notificationType == 'SHOP_REJECTED')) {

      // Utiliser le callback si défini, sinon fallback
      if (onNotificationTap != null) {
        onNotificationTap!('/seller', null);
      }
    }

    // Toutes les notifs liées à une commande → détail commande
    if (entityType == 'ORDER' && entityId != null && entityId.isNotEmpty) {
      onNotificationTap!('/orders/$entityId', null);
      return;
    }

    // Tu peux ajouter d'autres cas ici plus tard :
    // - ORDER_CONFIRMED → /orders/:id
    // - PRODUCT_LOW_STOCK → /seller/products
  }

  // ── Helpers de sérialisation ──────────────────────────────────────
  String _serializePayload(Map<String, dynamic> data) {
    // Ne garder que les champs utiles pour la navigation
    final filtered = {
      'entityType': data['entityType'] ?? '',
      'notificationType': data['notificationType'] ?? '',
      'entityId': data['entityId'] ?? '',
    };
    return Uri(queryParameters: filtered).query;
  }

  Map<String, String> _deserializePayload(String payload) {
    return Uri.splitQueryString(payload);
  }

  Future<void> _uploadToken(String token) async {
    try {
      await _client.dio.patch(
        ApiEndpoints.updateFcmToken,
        data: {'fcmToken': token},
      );
    } catch (_) {}
  }
}