import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplenou/features/cart/providers/cart_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../../core/router/app_router.dart';
import '../../home/screens/home_screen.dart' show bottomNavIndexProvider;
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../providers/catalogue_provider.dart';
import '../widgets/product_card.dart';

class CatalogueScreen extends ConsumerStatefulWidget {
  const CatalogueScreen({super.key});
  @override
  ConsumerState<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends ConsumerState<CatalogueScreen> {
  final _searchCtrl  = TextEditingController();
  final _scrollCtrl  = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 300) {
      final cat = ref.read(selectedCategoryProvider);
      ref.read(catalogueProvider.notifier).loadMore(
        keyword: _searchCtrl.text, categoryId: cat,
      );
    }
  }

  void _onSearch(String query) {
    ref.read(searchQueryProvider.notifier).state = query;
    final cat = ref.read(selectedCategoryProvider);
    ref.read(catalogueProvider.notifier).refresh(keyword: query, categoryId: cat);
  }

  void _onCategoryTap(String? id) {
    ref.read(selectedCategoryProvider.notifier).state = id;
    ref.read(catalogueProvider.notifier).refresh(
      keyword: _searchCtrl.text, categoryId: id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs           = Theme.of(context).colorScheme;
    final catalogue    = ref.watch(catalogueProvider);
    final categories   = ref.watch(categoriesProvider);
    final selectedCat  = ref.watch(selectedCategoryProvider);
    final top          = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: RefreshIndicator(
        color:       AppColors.primary,
        onRefresh: () => ref.read(catalogueProvider.notifier).refresh(
          keyword: _searchCtrl.text, categoryId: selectedCat,
        ),
        child: CustomScrollView(
          controller: _scrollCtrl,
          slivers: [

            // ── Header ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, top + 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Titre
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Découvrir',
                                  style: AppTypography.displaySmall.copyWith(color: cs.onSurface))
                                  .animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),
                              Text('Des produits locaux de qualité',
                                  style: AppTypography.bodySmall.copyWith(color: cs.onSurfaceVariant))
                                  .animate(delay: 80.ms).fadeIn(duration: 400.ms),
                            ],
                          ),
                        ),
                        // Bouton notifications — fonctionnel
                        _NotificationBell(),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Barre de recherche
                    _SearchBar(
                      controller: _searchCtrl,
                      onSubmit:   _onSearch,
                    ).animate(delay: 100.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // ── Filtres catégories ──────────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40,
                child: categories.when(
                  loading: () => const SizedBox.shrink(),
                  error:   (_, __) => const SizedBox.shrink(),
                  data: (cats) => ListView(
                    padding:       const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    children: [
                      // "Tout" chip
                      _CategoryChip(
                        label:    'Tout',
                        selected: selectedCat == null,
                        onTap:    () => _onCategoryTap(null),
                      ),
                      const SizedBox(width: 8),
                      ...cats.map((cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CategoryChip(
                          label:    cat.name,
                          selected: selectedCat == cat.id,
                          onTap:    () => _onCategoryTap(cat.id),
                        ),
                      )),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // ── Grille produits ─────────────────────────────────────
            catalogue.isLoading
                ? SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
    sliver: SliverGrid(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 14,
    crossAxisSpacing: 14,
    childAspectRatio: 0.60,  // ← corrigé
    ),
                delegate: SliverChildBuilderDelegate(
                      (_, __) => const ProductCardSkeleton(),
                  childCount: 6,
                ),
              ),
            )
                : catalogue.products.isEmpty
                ? SliverFillRemaining(
              child: _EmptyState(
                onReset: () {
                  _searchCtrl.clear();
                  _onCategoryTap(null);
                },
              ),
            )
                : SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    sliver: SliverGrid(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 14,
    crossAxisSpacing: 14,
    childAspectRatio: 0.60,  // ← corrigé
    ),
                delegate: SliverChildBuilderDelegate(
                      (_, i) {
                    final product = catalogue.products[i];
                    return ProductCard(
                      product:    product,
                      onTap: () {
                        context.push(AppRoutes.productDetail(product.id));
                      },
                      onAddToCart: () {
                        ref.read(cartProvider.notifier).addItem(product.id, 1);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ajouté au panier'), duration: Duration(seconds: 1)),
                        );
                      },
                    ).animate(delay: (i * 40).ms).fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                  childCount: catalogue.products.length,
                ),
              ),
            ),

            // ── Loading more ────────────────────────────────────────
            if (catalogue.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

// ── Barre de recherche ───────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onSubmit;
  const _SearchBar({required this.controller, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: cs.outline),
      ),
      child: TextField(
        controller: controller,
        onSubmitted: onSubmit,
        style: AppTypography.bodyMedium.copyWith(color: cs.onSurface),
        textInputAction: TextInputAction.search,
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: 'Rechercher un produit…',
          hintStyle: AppTypography.bodyMedium.copyWith(color: cs.onSurfaceVariant),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: cs.onSurfaceVariant),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
        ),
      ),
    );
  }
}

// ── Chip catégorie ───────────────────────────────────────────────────
class _CategoryChip extends StatelessWidget {
  final String   label;
  final bool     selected;
  final VoidCallback onTap;
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : cs.surfaceContainer,
          borderRadius: AppRadius.pill,
          border: Border.all(color: selected ? AppColors.primary : cs.outline),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: selected ? Colors.black : cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ── État vide ────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onReset;
  const _EmptyState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 56, color: cs.onSurfaceVariant.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text('Aucun produit trouvé',
                style: AppTypography.headingSmall.copyWith(color: cs.onSurface)),
            const SizedBox(height: 8),
            Text('Essayez un autre terme ou une autre catégorie.',
                style: AppTypography.bodySmall.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onReset,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: AppRadius.pill,
                ),
                child: Text('Réinitialiser',
                    style: AppTypography.labelMedium.copyWith(color: AppColors.primary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bouton notification avec badge dynamique ─────────────────────────
class _NotificationBell extends ConsumerWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs     = Theme.of(context).colorScheme;
    final unread = ref.watch(unreadCountProvider);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        // Bascule sur l'onglet Notifications (index 3) dans HomeScreen
        ref.read(bottomNavIndexProvider.notifier).state = 3;
      },
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          color:        cs.surfaceContainer,
          borderRadius: AppRadius.smAll,
          border:       Border.all(color: cs.outline),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              unread > 0
                  ? Icons.notifications_rounded
                  : Icons.notifications_outlined,
              size:  20,
              color: cs.onSurface,
            ),
            // Badge dynamique — visible seulement si unread > 0
            if (unread > 0)
              Positioned(
                top: 7, right: 7,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  constraints: const BoxConstraints(
                      minWidth: 14, minHeight: 14),
                  decoration: BoxDecoration(
                    color:  AppColors.error,
                    shape:  BoxShape.circle,
                    border: Border.all(
                        color: cs.surfaceContainer, width: 1.5),
                  ),
                  child: Center(child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: TextStyle(
                      color:    Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  )),
                ),
              ),
          ],
        ),
      ),
    );
  }
}