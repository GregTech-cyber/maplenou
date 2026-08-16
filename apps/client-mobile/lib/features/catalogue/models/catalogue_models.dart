class Category {
  final String  id;
  final String  name;
  final String  slug;
  final String? iconUrl;
  final String? parentId;

  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.iconUrl,
    this.parentId,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id:       j['id']       as String,
    name:     j['name']     as String,
    slug:     j['slug']     as String,
    iconUrl:  j['iconUrl']  as String?,
    parentId: j['parentId'] as String?,
  );
}

class Product {
  final String  id;
  final String  name;
  final String? description;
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

  const Product({
    required this.id,
    required this.name,
    this.description,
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

  bool get hasDiscount   => discountPrice != null && discountPrice! < price;
  bool get isInStock     => stockQuantity > 0;
  double get discountPct => hasDiscount
      ? ((price - discountPrice!) / price * 100).roundToDouble()
      : 0;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id:              j['id']              as String,
    name:            j['name']            as String,
    description:     j['description']     as String?,
    price:           (j['price']          as num).toDouble(),
    discountPrice:   (j['discountPrice']  as num?)?.toDouble(),
    effectivePrice:  (j['effectivePrice'] as num).toDouble(),
    stockQuantity:   j['stockQuantity']   as int,
    status:          j['status']          as String,
    shopId:          j['shopId']          as String,
    shopName:        j['shopName']        as String,
    categoryId:      j['categoryId']      as String,
    categoryName:    j['categoryName']    as String,
    primaryImageUrl: j['primaryImageUrl'] as String?,
    createdAt:       j['createdAt']       as String,
  );
}

class PagedProducts {
  final List<Product> content;
  final int           totalElements;
  final int           totalPages;
  final int           number;
  final bool          last;

  const PagedProducts({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.number,
    required this.last,
  });

  factory PagedProducts.fromJson(Map<String, dynamic> j) => PagedProducts(
    content:       (j['content'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList(),
    totalElements: j['totalElements'] as int,
    totalPages:    j['totalPages']    as int,
    number:        j['number']        as int,
    last:          j['last']          as bool,
  );
}