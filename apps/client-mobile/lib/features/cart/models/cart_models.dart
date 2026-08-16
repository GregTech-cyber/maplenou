class CartItem {
  final String  id;
  final String  productId;
  final String  productName;
  final String? productImageUrl;
  final String  shopName;
  final double  unitPrice;
  final int     quantity;

  const CartItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    required this.shopName,
    required this.unitPrice,
    required this.quantity,
  });

  double get subtotal => unitPrice * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
    id:              id,
    productId:       productId,
    productName:     productName,
    productImageUrl: productImageUrl,
    shopName:        shopName,
    unitPrice:       unitPrice,
    quantity:        quantity ?? this.quantity,
  );

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
    id:              j['id']              as String,
    productId:       j['productId']       as String,
    productName:     j['productName']     as String,
    productImageUrl: j['productImageUrl'] as String?,
    shopName:        j['shopName']        as String? ?? '',
    unitPrice:       (j['unitPrice']      as num).toDouble(),
    quantity:        j['quantity']        as int,
  );
}

class Cart {
  final String         id;
  final List<CartItem> items;

  const Cart({required this.id, required this.items});

  double get total    => items.fold(0, (sum, i) => sum + i.subtotal);
  int    get count    => items.fold(0, (sum, i) => sum + i.quantity);
  bool   get isEmpty  => items.isEmpty;

  factory Cart.fromJson(Map<String, dynamic> j) => Cart(
    id:    j['id'] as String,
    items: (j['items'] as List? ?? [])
        .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
