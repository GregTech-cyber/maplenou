class ProductModel {
  final String  id;
  final String  name;
  final String  description;
  final double  price;
  final double? discountPrice;
  final double  effectivePrice;
  final int     stockQuantity;
  final String  status;
  final String  shopId;
  final String  shopName;
  final String  categoryId;
  final String  categoryName;
  final String? primaryImageUrl;
  final String  createdAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.discountPrice,
    required this.effectivePrice,
    required this.stockQuantity,
    required this.status,
    required this.shopId,
    required this.shopName,
    required this.categoryId,
    required this.categoryName,
    this.primaryImageUrl,
    required this.createdAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> j) => ProductModel(
    id:              j['id']             as String,
    name:            j['name']           as String,
    description:     j['description']    as String? ?? '',
    price:           (j['price']         as num).toDouble(),
    discountPrice:   (j['discountPrice'] as num?)?.toDouble(),
    effectivePrice:  (j['effectivePrice']as num).toDouble(),
    stockQuantity:   j['stockQuantity']  as int,
    status:          j['status']         as String,
    shopId:          j['shopId']         as String,
    shopName:        j['shopName']       as String,
    categoryId:      j['categoryId']     as String,
    categoryName:    j['categoryName']   as String,
    primaryImageUrl: j['primaryImageUrl']as String?,
    createdAt:       j['createdAt']      as String,
  );

  bool get hasDiscount     => discountPrice != null;
  bool get isOutOfStock    => status == 'OUT_OF_STOCK' || stockQuantity == 0;

  int get discountPercent {
    if (!hasDiscount) return 0;
    return (((price - discountPrice!) / price) * 100).round();
  }
}


class CategoryModel {
  final String  id;
  final String  name;
  final String  slug;
  final String? iconUrl;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.iconUrl,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) => CategoryModel(
    id:      j['id']      as String,
    name:    j['name']    as String,
    slug:    j['slug']    as String,
    iconUrl: j['iconUrl'] as String?,
  );
}