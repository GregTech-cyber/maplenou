import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/catalogue/screens/product_detail_screen.dart';
import '../../features/checkout/screens/checkout_screen.dart';
import '../../features/orders/screens/orders_detail_screen.dart';
import '../../features/seller/screens/seller_dashboard_screen.dart';
import '../../features/seller/screens/product_form_screen.dart';
import '../../features/catalogue/models/catalogue_models.dart';

abstract final class AppRoutes {
  static const String splash           = '/';
  static const String onboarding       = '/onboarding';
  static const String login            = '/login';
  static const String register         = '/register';
  static const String home             = '/home';
  static const String checkout         = '/checkout';
  static const String sellerDashboard  = '/seller';
  static const String sellerNewProduct = '/seller/product/new';
  static String productDetail(String id)     => '/product/$id';
  static String sellerEditProduct(String id) => '/seller/product/$id';
  static String orderDetail(String id) => '/orders/$id';
}

// Clé exportée — utilisée par main.dart pour la navigation depuis les notifs
final rootNavigatorKey = GlobalKey<NavigatorState>();

// ── Notifier Listenable ───────────────────────────────────────────────
// GoRouter.refreshListenable écoute ce notifier.
// Dès que authProvider change d'état, on notifie GoRouter de réévaluer
// son redirect — c'est lui qui déclenchera la navigation, pas le widget.
class _AuthNotifier extends ChangeNotifier {
  final Ref _ref;
  AuthState _state;

  _AuthNotifier(this._ref)
      : _state = _ref.read(authProvider) {
    _ref.listen<AuthState>(authProvider, (_, next) {
      _state = next;
      notifyListeners(); // GoRouter réévalue le redirect
    });
  }

  AuthState get state => _state;
}

final _authNotifierProvider = Provider<_AuthNotifier>((ref) {
  return _AuthNotifier(ref);
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(_authNotifierProvider);

  return GoRouter(
    navigatorKey:     rootNavigatorKey,
    initialLocation:  AppRoutes.splash,
    debugLogDiagnostics: true,
    // GoRouter surveille ce Listenable et réévalue redirect à chaque notify
    refreshListenable: authNotifier,

    redirect: (context, state) {
      final loc       = state.matchedLocation;
      final authState = authNotifier.state;

      // ── AuthInitial : pas de token stocké ───────────────────────
      if (authState is AuthInitial) {
        const allowed = {
          AppRoutes.splash,
          AppRoutes.onboarding,
          AppRoutes.login,
          AppRoutes.register,
        };
        return allowed.contains(loc) ? null : AppRoutes.splash;
      }

      // ── AuthLoading : login en cours ─────────────────────────────
      // Ne pas rediriger — laisser le spinner s'afficher
      if (authState is AuthLoading) return null;

      // ── AuthError : identifiants incorrects ──────────────────────
      // Ne pas rediriger — ref.listen dans LoginScreen affiche l'erreur
      if (authState is AuthError) return null;

      // ── AuthSuccess : connecté ───────────────────────────────────
      final isAuth   = authState is AuthSuccess;
      final isSeller = isAuth &&
          (authState as AuthSuccess).user.role == 'SELLER';

      const publicRoutes = {
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.register,
      };

      // Connecté sur une route publique → Home
      if (isAuth && publicRoutes.contains(loc)) {
        return AppRoutes.home;
      }

      // Route vendeur réservée aux SELLER
      if (loc.startsWith('/seller') && !isSeller) {
        return AppRoutes.home;
      }

      // Route protégée sans être connecté
      if (!isAuth && !publicRoutes.contains(loc)) {
        return AppRoutes.login;
      }

      return null;
    },

    routes: [
      GoRoute(
        path:    AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path:    AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path:    AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path:    AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path:    AppRoutes.home,
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (_, state) => ProductDetailScreen(
            productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path:    AppRoutes.checkout,
        builder: (_, __) => const CheckoutScreen(),
      ),
      GoRoute(
        path:    AppRoutes.sellerDashboard,
        builder: (_, __) => const SellerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.sellerNewProduct,
        builder: (_, state) => ProductFormScreen(
            shopId: state.extra as String),
      ),
      GoRoute(
        path: '/seller/product/:id',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ProductFormScreen(
            shopId:  extra['shopId']  as String,
            product: extra['product'] as Product,
          );
        },
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (_, state) => OrderDetailScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),
    ],
  );
});