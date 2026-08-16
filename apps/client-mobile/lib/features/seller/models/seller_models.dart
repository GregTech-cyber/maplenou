import '../../../core/theme/app_colors.dart';
import 'package:flutter/material.dart';

// Statuts boutique

enum ShopStatus {
  pending, approved, suspended, rejected;

  String get label => switch (this) {
    ShopStatus.pending   => 'En attente',
    ShopStatus.approved  => 'Active',
    ShopStatus.suspended => 'Suspendue',
    ShopStatus.rejected  => 'Rejetée',
  };

  Color get color => switch (this) {
    ShopStatus.pending   => AppColors.warning,
    ShopStatus.approved  => AppColors.success,
    ShopStatus.suspended => AppColors.error,
    ShopStatus.rejected  => AppColors.error,
  };

  static ShopStatus fromString(String s) =>
      ShopStatus.values.firstWhere(
            (e) => e.name.toUpperCase() == s.toUpperCase(),
        orElse: () => ShopStatus.pending,
      );
}

// Modèle boutique

class SellerShop {
  final String     id;
  final String     name;
  final String?    description;
  final String?    logoUrl;
  final String?    bannerUrl;
  final ShopStatus status;
  final int        productCount;
  final int        orderCount;
  final double     totalRevenue;

  const SellerShop({
    required this.id,
    required this.name,
    this.description,
    this.logoUrl,
    this.bannerUrl,
    required this.status,
    required this.productCount,
    required this.orderCount,
    required this.totalRevenue,
  });

  factory SellerShop.fromJson(Map<String, dynamic> j) => SellerShop(
    id:           j['id']           as String,
    name:         j['name']         as String,
    description:  j['description']  as String?,
    logoUrl:      j['logoUrl']      as String?,
    bannerUrl:    j['bannerUrl']    as String?,
    status:       ShopStatus.fromString(j['status'] as String? ?? 'PENDING'),
    productCount: j['productCount'] as int?    ?? 0,
    orderCount:   j['orderCount']   as int?    ?? 0,
    totalRevenue: (j['totalRevenue'] as num?)?.toDouble() ?? 0,
  );
}

// Requête création / édition boutique

class ShopRequest {
  final String  name;
  final String? description;

  const ShopRequest({required this.name, this.description});

  Map<String, dynamic> toJson() => {
    'name': name,
    if (description != null) 'description': description,
  };
}

// Requête création / édition produit
//
// imageUrl : URL Cloudinary déjà uploadée côté Flutter.
// Le backend reçoit directement l'URL — il n'a pas à gérer l'upload.

class ProductRequest {
  final String  name;
  final String? description;
  final double  price;
  final double? discountPrice;
  final int     stockQuantity;
  final String  categoryId;

  const ProductRequest({
    required this.name,
    this.description,
    required this.price,
    this.discountPrice,
    required this.stockQuantity,
    required this.categoryId
  });

  Map<String, dynamic> toJson() => {
    'name':          name,
    if (description   != null) 'description':   description,
    'price':         price,
    if (discountPrice != null) 'discountPrice': discountPrice,
    'stockQuantity': stockQuantity,
    'categoryId':    categoryId
  };
}