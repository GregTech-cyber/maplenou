import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/dio_client.dart';
import '../models/seller_models.dart';
import '../../catalogue/models/catalogue_models.dart';

sealed class ShopState { const ShopState(); }
class ShopInitial  extends ShopState { const ShopInitial(); }
class ShopLoading  extends ShopState { const ShopLoading(); }
class ShopLoaded   extends ShopState {
  final SellerShop shop;
  const ShopLoaded(this.shop);
}
class ShopNone    extends ShopState { const ShopNone(); }  // pas encore de boutique
class ShopError   extends ShopState {
  final String message;
  const ShopError(this.message);
}

final sellerShopProvider =
StateNotifierProvider<SellerShopNotifier, ShopState>((ref) {
  return SellerShopNotifier(ref.read(dioClientProvider));
});

class SellerShopNotifier extends StateNotifier<ShopState> {
  final DioClient _client;
  SellerShopNotifier(this._client) : super(const ShopInitial()) {
    fetch();
  }

  Future<void> fetch() async {
    state = const ShopLoading();
    try {
      final res  = await _client.dio.get('/api/shops/my');
      final shop = SellerShop.fromJson(
          res.data['data'] as Map<String, dynamic>);
      state = ShopLoaded(shop);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        state = const ShopNone();
      } else {
        state = const ShopError('Erreur lors du chargement de la boutique.');
      }
    }
  }

  Future<void> create(ShopRequest req) async {
    state = const ShopLoading();
    try {
      final res  = await _client.dio.post('/api/shops', data: req.toJson());
      final shop = SellerShop.fromJson(
          res.data['data'] as Map<String, dynamic>);
      state = ShopLoaded(shop);
    } catch (_) {
      state = const ShopError('Impossible de créer la boutique.');
    }
  }

  Future<void> update(String shopId, ShopRequest req) async {
    try {
      final res  = await _client.dio.put(
          '/api/shops/$shopId', data: req.toJson());
      final shop = SellerShop.fromJson(
          res.data['data'] as Map<String, dynamic>);
      state = ShopLoaded(shop);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> uploadLogo(String shopId, XFile file) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path,
          filename: file.name),
    });
    final res = await _client.dio.post(
        '/api/shops/$shopId/logo', data: form);
    final shop = SellerShop.fromJson(
        res.data['data'] as Map<String, dynamic>);
    state = ShopLoaded(shop);
  }
}

sealed class SellerProductsState { const SellerProductsState(); }
class SellerProductsLoading extends SellerProductsState { const SellerProductsLoading(); }
class SellerProductsLoaded  extends SellerProductsState {
  final List<Product> products;
  final bool hasMore;
  const SellerProductsLoaded(this.products, {this.hasMore = false});
}
class SellerProductsError extends SellerProductsState {
  final String message;
  const SellerProductsError(this.message);
}

final sellerProductsProvider =
StateNotifierProvider<SellerProductsNotifier, SellerProductsState>(
        (ref) => SellerProductsNotifier(ref.read(dioClientProvider)));

class SellerProductsNotifier extends StateNotifier<SellerProductsState> {
  final DioClient _client;
  int _page = 0;

  SellerProductsNotifier(this._client)
      : super(const SellerProductsLoading()) {
    fetch();
  }

  Future<void> fetch({bool refresh = false}) async {
    if (refresh) _page = 0;
    if (_page == 0) state = const SellerProductsLoading();

    try {
      final res     = await _client.dio.get('/api/products/me',
          queryParameters: {'page': _page, 'size': 20});
      final body    = res.data['data'] as Map<String, dynamic>;
      final content = (body['content'] as List)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
      final hasMore = !(body['last'] as bool? ?? true);

      final existing = (state is SellerProductsLoaded && !refresh)
          ? (state as SellerProductsLoaded).products
          : <Product>[];

      state = SellerProductsLoaded([...existing, ...content],
          hasMore: hasMore);
      _page++;
    } catch (_) {
      state = const SellerProductsError(
          'Impossible de charger vos produits.');
    }
  }

  Future<void> createProduct(String shopId, ProductRequest req, XFile? image) async {
    final payload = {
      'shopId': shopId,
      'categoryId': req.categoryId,
      'name': req.name,
      'description': req.description,
      'price': req.price,
      'stockQuantity': req.stockQuantity,
      if (req.discountPrice != null) 'discountPrice': req.discountPrice,
    };

    final res = await _client.dio.post('/api/products', data: payload);
    final product = Product.fromJson(res.data['data'] as Map<String, dynamic>);

    if (image != null) {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(image.path, filename: image.name),
      });

      await _client.dio.post(
        '/api/products/${product.id}/images',
        data: formData,
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
        ),
      );
    }

    await fetch(refresh: true);
  }

  Future<void> updateProduct(String productId, ProductRequest req) async {
    final payload = {
      'name': req.name,
      'description': req.description,
      'price': req.price,
      'stockQuantity': req.stockQuantity,
      'categoryId': req.categoryId,
      if (req.discountPrice != null) 'discountPrice': req.discountPrice,
    };

    await _client.dio.put(
      '/api/products/$productId',
      data: payload,
    );

    await fetch(refresh: true);
  }

  Future<void> deleteProduct(String productId) async {
    await _client.dio.delete('/api/products/$productId');
    if (state is SellerProductsLoaded) {
      final updated = (state as SellerProductsLoaded)
          .products
          .where((p) => p.id != productId)
          .toList();
      state = SellerProductsLoaded(updated,
          hasMore: (state as SellerProductsLoaded).hasMore);
    }
  }

  Future<void> uploadProductImage(String productId, XFile image) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(image.path, filename: image.name),
    });

    await _client.dio.post(
      '/api/products/$productId/images',
      data: formData,
      options: Options(
        headers: {'Content-Type': 'multipart/form-data'},
      ),
    );

    await fetch(refresh: true);
  }
}