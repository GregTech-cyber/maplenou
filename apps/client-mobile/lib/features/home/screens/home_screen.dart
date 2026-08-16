import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/notifications/providers/notification_provider.dart';
import '../../../features/notifications/services/notification_service.dart';
import '../../catalogue/screens/catalogue_screen.dart';
import '../../cart/screens/cart_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../profile/screens/profile_screen.dart';

// Provider partagé — permet à n'importe quel widget de changer d'onglet
final bottomNavIndexProvider = StateProvider<int>((ref) => 0);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _screens = const [
    CatalogueScreen(),
    CartScreen(),
    OrdersScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  bool _fcmInitDone = false;

  @override
  void initState() {
    super.initState();
    // Init FCM ici — on est post-login, AuthSuccess est confirmé,
    // le token JWT est dans les headers Dio → pas de 403
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_fcmInitDone) {
        _fcmInitDone = true;
        ref.read(notificationServiceProvider).init();
      }
    });
  }

  void _onTabTap(int index) {
    if (index == ref.read(bottomNavIndexProvider)) return;
    HapticFeedback.selectionClick();
    ref.read(bottomNavIndexProvider.notifier).state = index;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(bottomNavIndexProvider);
    final user         = ref.watch(currentUserProvider);
    final isSeller     = user?.role == 'SELLER';

    // Déclenche le fetch du count dès que HomeScreen est monté
    // (même sans ouvrir l'écran Notifications)
    ref.watch(unreadCountFetchProvider);

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: _screens),
      // FAB vendeur — accès rapide au dashboard
      floatingActionButton: isSeller
          ? FloatingActionButton.small(
        onPressed: () => context.push(AppRoutes.sellerDashboard),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        tooltip: 'Ma boutique',
        child: const Icon(Icons.storefront_rounded, size: 20),
      )
          : null,
      bottomNavigationBar: _MknBottomNav(
        currentIndex: currentIndex,
        onTap:        _onTabTap,
      ),
    );
  }
}

// Nav items
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String   label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

const _navItems = [
  _NavItem(
    icon:       Icons.storefront_outlined,
    activeIcon: Icons.storefront_rounded,
    label:      'Catalogue',
  ),
  _NavItem(
    icon:       Icons.shopping_cart_outlined,
    activeIcon: Icons.shopping_cart_rounded,
    label:      'Panier',
  ),
  _NavItem(
    icon:       Icons.receipt_long_outlined,
    activeIcon: Icons.receipt_long_rounded,
    label:      'Commandes',
  ),
  _NavItem(
    icon:       Icons.notifications_none_rounded,
    activeIcon: Icons.notifications_rounded,
    label:      'Notifs',
  ),
  _NavItem(
    icon:       Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    label:      'Profil',
  ),
];

// Bottom nav custom
class _MknBottomNav extends ConsumerWidget {
  final int currentIndex;
  final void Function(int) onTap;
  const _MknBottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final unread = ref.watch(unreadCountProvider);

    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottom + 10),
      decoration: BoxDecoration(
        color:  cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_navItems.length, (i) {
          final item       = _navItems[i];
          final selected   = i == currentIndex;
          final showBadge  = i == 3 && unread > 0;

          // Expanded doit être AUTOUR du GestureDetector, pas dedans
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: AppDuration.normal,
                  width: 40, height: 28,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Center(child: Icon(
                      selected ? item.activeIcon : item.icon,
                      size: 20,
                      color: selected
                          ? AppColors.primary : cs.onSurfaceVariant,
                    )),
                    // Badge non-lu — visible uniquement sur l'onglet Notifs (index 3)
                    if (showBadge)
                      Positioned(
                        top: 2, right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          constraints: const BoxConstraints(
                              minWidth: 14, minHeight: 14),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: cs.surfaceContainerLow, width: 1.5),
                          ),
                          child: Center(child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          )),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: AppDuration.fast,
                  style: AppTypography.labelSmall.copyWith(
                    color: selected
                        ? AppColors.primary : cs.onSurfaceVariant,
                    fontWeight: selected
                        ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 10,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}