import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum NotificationType {
  orderConfirmed,
  orderShipped,
  orderDelivered,
  orderCancelled,
  paymentSuccess,
  paymentFailed,
  newProduct,
  promotion,
  system;

  String get label => switch (this) {
    NotificationType.orderConfirmed  => 'Commande confirmée',
    NotificationType.orderShipped    => 'En livraison',
    NotificationType.orderDelivered  => 'Livrée',
    NotificationType.orderCancelled  => 'Annulée',
    NotificationType.paymentSuccess  => 'Paiement reçu',
    NotificationType.paymentFailed   => 'Paiement échoué',
    NotificationType.newProduct      => 'Nouveau produit',
    NotificationType.promotion       => 'Promotion',
    NotificationType.system          => 'Système',
  };

  IconData get icon => switch (this) {
    NotificationType.orderConfirmed  => Icons.check_circle_outline_rounded,
    NotificationType.orderShipped    => Icons.local_shipping_outlined,
    NotificationType.orderDelivered  => Icons.done_all_rounded,
    NotificationType.orderCancelled  => Icons.cancel_outlined,
    NotificationType.paymentSuccess  => Icons.payments_outlined,
    NotificationType.paymentFailed   => Icons.error_outline_rounded,
    NotificationType.newProduct      => Icons.storefront_outlined,
    NotificationType.promotion       => Icons.local_offer_outlined,
    NotificationType.system          => Icons.notifications_outlined,
  };

  Color get color => switch (this) {
    NotificationType.orderConfirmed  => AppColors.success,
    NotificationType.orderShipped    => AppColors.secondary,
    NotificationType.orderDelivered  => AppColors.success,
    NotificationType.orderCancelled  => AppColors.error,
    NotificationType.paymentSuccess  => AppColors.success,
    NotificationType.paymentFailed   => AppColors.error,
    NotificationType.newProduct      => AppColors.secondary,
    NotificationType.promotion       => AppColors.primary,
    NotificationType.system          => AppColors.info,
  };

  static NotificationType fromString(String s) =>
      NotificationType.values.firstWhere(
            (e) => e.name.toUpperCase() == s.toUpperCase(),
        orElse: () => NotificationType.system,
      );
}

class AppNotification {
  final String           id;
  final String           title;
  final String           body;
  final NotificationType type;
  final bool             isRead;
  final String?          entityId;
  final String?          entityType;
  final DateTime         createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    this.entityId,
    this.entityType,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id:         id,
    title:      title,
    body:       body,
    type:       type,
    isRead:     isRead ?? this.isRead,
    entityId:   entityId,
    entityType: entityType,
    createdAt:  createdAt,
  );

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id:         j['id'] as String,
    title:      j['title'] as String,
    body:       j['body'] as String,
    type:       NotificationType.fromString(j['type'] as String? ?? 'SYSTEM'),
    isRead:     j['read'] as bool? ?? false,
    entityId:   j['entityId'] as String?,
    entityType: j['entityType'] as String?,
    createdAt:  DateTime.parse(j['createdAt'] as String),
  );
}