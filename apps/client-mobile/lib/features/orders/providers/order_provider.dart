import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/order_models.dart';

// États

sealed class OrdersState { const OrdersState(); }
class OrdersInitial extends OrdersState { const OrdersInitial(); }
class OrdersLoading extends OrdersState { const OrdersLoading(); }
class OrdersLoaded  extends OrdersState {
  final List<Order> orders;
  final bool        hasMore;
  const OrdersLoaded(this.orders, {this.hasMore = false});
}
class OrdersError extends OrdersState {
  final String message;
  const OrdersError(this.message);
}
class OrderPlacing extends OrdersState { const OrderPlacing(); }
class OrderPlaced  extends OrdersState {
  final PaymentInitResponse paymentResponse;
  const OrderPlaced(this.paymentResponse);
}


// Provider

final ordersProvider =
StateNotifierProvider<OrdersNotifier, OrdersState>((ref) {
  return OrdersNotifier(ref.read(dioClientProvider));
});

class OrdersNotifier extends StateNotifier<OrdersState> {
  final DioClient _client;
  int     _page         = 0;
  String? _statusFilter;

  OrdersNotifier(this._client) : super(const OrdersInitial()) {
    fetch();
  }

  Future<void> fetch({bool refresh = false}) async {
    if (refresh) _page = 0;
    if (_page == 0) state = const OrdersLoading();

    try {
      final res = await _client.dio.get(
        ApiEndpoints.myOrders,
        queryParameters: {
          'page': _page,
          'size': 15,
          if (_statusFilter != null) 'status': _statusFilter,
        },
      );
      final body    = res.data['data'] as Map<String, dynamic>;
      final content = (body['content'] as List)
          .map((e) => Order.fromJson(e as Map<String, dynamic>))
          .toList();
      final hasMore = !(body['last'] as bool? ?? true);

      final existing = (state is OrdersLoaded && !refresh)
          ? (state as OrdersLoaded).orders
          : <Order>[];

      state = OrdersLoaded([...existing, ...content], hasMore: hasMore);
      _page++;
    } catch (e, stack) {
      debugPrint('OrdersError: $e');
      debugPrint('Stack: $stack');
      state = const OrdersError('Impossible de charger les commandes.');
    }
  }

  void filterByStatus(String? status) {
    _statusFilter = status;
    fetch(refresh: true);
  }

  Future<PaymentInitResponse> placeOrder(PlaceOrderRequest request) async {
    state = const OrderPlacing();
    try {
      final response = await _client.dio.post(
        ApiEndpoints.placeOrder,
        data: request.toJson(),
      );
      final paymentResponse = PaymentInitResponse.fromJson(
          response.data['data'] as Map<String, dynamic>);

      state = OrderPlaced(paymentResponse);
      await fetch(refresh: true);
      return paymentResponse;
    } catch (_) {
      state = const OrdersError('Erreur lors de la commande.');
      rethrow;
    }
  }
}