abstract final class ApiEndpoints {

  static const String login    = '/api/auth/login';
  static const String register = '/api/auth/register';

  static const String products   = '/api/products';
  static const String categories = '/api/categories';

  static String productDetail(String id)      => '/api/products/$id';
  static String productsByCategory(String id) => '/api/products/category/$id';
  static String productsByShop(String id)     => '/api/products/shop/$id';

  static const String shops = '/api/shops';
  static String shopDetail(String id) => '/api/shops/my';

  static const String cart      = '/api/cart';
  static const String cartItems = '/api/cart/items';
  static String cartItem(String id) => '/api/cart/items/$id';

  static const String orders    = '/api/orders';
  static const String myOrders  = '/api/orders/my';          // ← ajouté
  static const String placeOrder = '/api/orders';            // ← ajouté (POST)
  static String orderDetail(String id) => '/api/orders/my/$id';

  static const String initPayment = '/api/payments/init';
  static String verifyPayment(String ref) =>
      '/api/payments/verify?providerReference=$ref';

  static const String notifications          = '/api/notifications';
  static const String notificationsUnread    = '/api/notifications/unread';
  static const String notificationsUnreadCount =
      '/api/notifications/unread/count';
  static String markNotificationRead(String id) =>
      '/api/notifications/$id/read';
  static const String markAllRead = '/api/notifications/read-all';

  static const String profile        = '/api/users/me';
  static const String updateFcmToken = '/api/users/me/fcm-token';

  static String reviews(String productId) =>
      '/api/products/$productId/reviews';
}