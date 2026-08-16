import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum OrderStatus {
  pending,
  confirmed,
  processing,
  shipped,
  delivered,
  cancelled,
  refunded;

  String get label => switch (this) {
    OrderStatus.pending    => 'En attente',
    OrderStatus.confirmed  => 'Confirmée',
    OrderStatus.processing => 'En préparation',
    OrderStatus.shipped    => 'Expédiée',
    OrderStatus.delivered  => 'Livrée',
    OrderStatus.cancelled  => 'Annulée',
    OrderStatus.refunded   => 'Remboursée',
  };

  Color get color => switch (this) {
    OrderStatus.pending    => AppColors.warning,
    OrderStatus.confirmed  => AppColors.info,
    OrderStatus.processing => AppColors.secondary,
    OrderStatus.shipped    => AppColors.accent,
    OrderStatus.delivered  => AppColors.success,
    OrderStatus.cancelled  => AppColors.error,
    OrderStatus.refunded   => AppColors.error,
  };

  IconData get icon => switch (this) {
    OrderStatus.pending    => Icons.hourglass_empty_rounded,
    OrderStatus.confirmed  => Icons.payments_rounded,
    OrderStatus.processing => Icons.inventory_2_outlined,
    OrderStatus.shipped    => Icons.local_shipping_outlined,
    OrderStatus.delivered  => Icons.check_circle_outline_rounded,
    OrderStatus.cancelled  => Icons.cancel_outlined,
    OrderStatus.refunded   => Icons.replay_rounded,
  };

  // Les statuts pour lesquels l'acheteur peut encore agir
  bool get canCancel => this == OrderStatus.pending;

  static OrderStatus fromString(String s) =>
      OrderStatus.values.firstWhere(
            (e) => e.name.toUpperCase() == s.toUpperCase(),
        orElse: () => OrderStatus.pending,
      );
}

enum PaymentMethod {
  tmoney, flooz, stripe;

  String get label => switch (this) {
    PaymentMethod.tmoney => 'T-Money',
    PaymentMethod.flooz  => 'Flooz',
    PaymentMethod.stripe => 'Carte bancaire',
  };

  String get icon => switch (this) {
    PaymentMethod.tmoney => '📱',
    PaymentMethod.flooz  => '📱',
    PaymentMethod.stripe => '💳',
  };

  static PaymentMethod fromString(String s) =>
      PaymentMethod.values.firstWhere(
            (e) => e.name.toUpperCase() == s.toUpperCase(),
        orElse: () => PaymentMethod.tmoney,
      );
}

class OrderItem {
  final String productId;
  final String productName;
  final int    quantity;
  final double unitPrice;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  double get subtotal => unitPrice * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    productId:   j['productId']   as String,
    productName: j['productName'] as String,
    quantity:    j['quantity']    as int,
    unitPrice:   (j['unitPrice']  as num).toDouble(),
  );
}

class Order {
  final String      id;
  final String      userId;
  final String      userName;
  final String      addressCity;
  final OrderStatus status;
  final double      totalAmount;
  final List<OrderItem> items;
  final DateTime      createdAt;
  final DateTime      updatedAt;

  const Order({
    required this.id,
    required this.userId,
    required this.userName,
    required this.addressCity,
    required this.status,
    required this.totalAmount,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    id:          j['id']          as String,
    userId:      j['userId']      as String? ?? '',
    userName:    j['userName']    as String? ?? '',
    addressCity: j['addressCity'] as String? ?? '',
    status:      OrderStatus.fromString(j['status'] as String),
    totalAmount: (j['totalAmount'] as num).toDouble(),
    items: (j['items'] as List? ?? [])
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    createdAt:   DateTime.parse(j['createdAt']   as String),
    updatedAt:   DateTime.parse(j['updatedAt']   as String),
  );
}

class PlaceOrderRequest {
  final String        addressCity;
  final PaymentMethod paymentMethod;
  final String?       phoneNumber;
  final String?       note;

  const PlaceOrderRequest({
    required this.addressCity,
    required this.paymentMethod,
    this.phoneNumber,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'shippingAddress': addressCity,
    'paymentMethod':   paymentMethod.name.toUpperCase(),
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    if (note != null)        'note':        note,
  };
}

class PaymentInitResponse {
  final String orderId;
  final String providerReference;
  final String redirectUrlOrClientSecret;
  final String status;

  PaymentInitResponse({
    required this.orderId,
    required this.providerReference,
    required this.redirectUrlOrClientSecret,
    required this.status,
  });

  factory PaymentInitResponse.fromJson(Map<String, dynamic> json) {
    return PaymentInitResponse(
      orderId: json['orderId'] as String,
      providerReference: json['providerReference'] as String,
      redirectUrlOrClientSecret: json['redirectUrlOrClientSecret'] as String,
      status: json['status'] as String,
    );
  }
}