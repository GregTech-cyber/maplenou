import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/cart_models.dart';

sealed class CartState { const CartState(); }
class CartInitial  extends CartState { const CartInitial(); }
class CartLoading  extends CartState { const CartLoading(); }
class CartLoaded   extends CartState {
  final Cart cart;
  const CartLoaded(this.cart);
}
class CartError    extends CartState {
  final String message;
  const CartError(this.message);
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref.read(dioClientProvider));
});

// Badge counter — nombre d'articles
final cartCountProvider = Provider<int>((ref) {
  final state = ref.watch(cartProvider);
  return state is CartLoaded ? state.cart.count : 0;
});

class CartNotifier extends StateNotifier<CartState> {
  final DioClient _client;
  CartNotifier(this._client) : super(const CartInitial()) { fetch(); }

  Future<void> fetch() async {
    state = const CartLoading();
    try {
      final res  = await _client.dio.get(ApiEndpoints.cart);
      final cart = Cart.fromJson(res.data['data'] as Map<String, dynamic>);
      state = CartLoaded(cart);
    } catch (_) {
      state = const CartError('Impossible de charger le panier.');
    }
  }

  Future<void> addItem(String productId, int quantity) async {
    try {
      await _client.dio.post(ApiEndpoints.cartItems,
          data: {'productId': productId, 'quantity': quantity});
      await fetch();
    } catch (_) {
      // Silencieux — le ProductCard gère le feedback visuel
    }
  }

  Future<void> updateQuantity(String itemId, int quantity) async {
    try {
      await _client.dio.put('${ApiEndpoints.cartItems}/$itemId',
          data: {'quantity': quantity});
      await fetch();
    } catch (_) {}
  }

  Future<void> removeItem(String itemId) async {
    try {
      await _client.dio.delete('${ApiEndpoints.cartItems}/$itemId');
      await fetch();
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _client.dio.delete(ApiEndpoints.cart);
      await fetch();
    } catch (_) {}
  }
}