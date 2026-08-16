import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplenou/core/network/dio_client.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/catalogue_models.dart';
import '../../cart/providers/cart_provider.dart';

// Provider par ID — fetch du produit depuis le backend
final _productByIdProvider = FutureProvider.autoDispose.family<Product, String>((ref, id) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/api/products/$id');
  return Product.fromJson(res.data['data'] as Map<String, dynamic>);
});

// Provider local : image active dans la galerie
final _activeImageProvider = StateProvider.autoDispose<int>((_) => 0);

// Provider local : quantité sélectionnée
final _quantityProvider = StateProvider.autoDispose<int>((_) => 1);

class ProductDetailScreen extends ConsumerWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs     = Theme.of(context).colorScheme;
    final async  = ref.watch(_productByIdProvider(productId));

    return async.when(
      loading: () => Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (_, __) => Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: Center(child: Text('Produit introuvable',
            style: AppTypography.bodyMedium)),
      ),
      data: (product) => _ProductDetailBody(product: product),
    );
  }
}

// ── Corps principal — reçoit le Product chargé ──────────────────────
class _ProductDetailBody extends ConsumerWidget {
  final Product product;
  const _ProductDetailBody({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs           = Theme.of(context).colorScheme;
    final bottom       = MediaQuery.paddingOf(context).bottom;
    final activeIndex  = ref.watch(_activeImageProvider);
    final quantity     = ref.watch(_quantityProvider);

    final images = [
      if (product.primaryImageUrl != null) product.primaryImageUrl!,
    ];

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Stack(
        children: [

          // Contenu scrollable
          CustomScrollView(
            slivers: [

              // Image hero + AppBar flottant
              SliverToBoxAdapter(
                child: _ImageSection(
                  product:     product,
                  images:      images,
                  activeIndex: activeIndex,
                  onImageTap:  (i) => ref.read(_activeImageProvider.notifier).state = i,
                ),
              ),

              // Corps
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([

                    // Boutique
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color:        AppColors.secondary.withOpacity(0.10),
                          borderRadius: AppRadius.pill,
                        ),
                        child: Text(
                          product.shopName,
                          style: AppTypography.labelSmall.copyWith(color: AppColors.secondary),
                        ),
                      ),
                      const Spacer(),
                      // Statut stock
                      _StockBadge(inStock: product.isInStock, qty: product.stockQuantity),
                    ]).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 12),

                    // Nom
                    Text(
                      product.name,
                      style: AppTypography.displaySmall.copyWith(color: cs.onSurface),
                    ).animate(delay: 40.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 16),

                    // Prix
                    _PriceRow(product: product)
                        .animate(delay: 80.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 24),

                    // Séparateur
                    Divider(color: cs.outline),

                    const SizedBox(height: 20),

                    // Description
                    if (product.description != null) ...[
                      Text('Description',
                          style: AppTypography.headingSmall.copyWith(color: cs.onSurface))
                          .animate(delay: 120.ms).fadeIn(duration: 350.ms),
                      const SizedBox(height: 10),
                      Text(
                        product.description!,
                        style: AppTypography.bodyMedium.copyWith(
                            color: cs.onSurfaceVariant, height: 1.7),
                      ).animate(delay: 140.ms).fadeIn(duration: 350.ms),
                      const SizedBox(height: 24),
                    ],

                    // Infos boutique
                    _ShopInfoCard(shopName: product.shopName, categoryName: product.categoryName)
                        .animate(delay: 160.ms).fadeIn(duration: 350.ms).slideY(begin: 0.08, end: 0),

                    const SizedBox(height: 24),

                    // Sélecteur de quantité
                    if (product.isInStock) ...[
                      Text('Quantité',
                          style: AppTypography.headingSmall.copyWith(color: cs.onSurface))
                          .animate(delay: 180.ms).fadeIn(duration: 350.ms),
                      const SizedBox(height: 12),
                      _QuantitySelector(
                        quantity:   quantity,
                        max:        product.stockQuantity,
                        onChanged: (val) =>
                        ref.read(_quantityProvider.notifier).state = val,
                      ).animate(delay: 200.ms).fadeIn(duration: 350.ms),
                    ],

                    // Espace pour la barre sticky
                    const SizedBox(height: 120),
                  ]),
                ),
              ),
            ],
          ),

          // ── Barre d'action sticky en bas ────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _StickyBottomBar(
              product:  product,
              quantity: quantity,
              bottom:   bottom,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Section image + galerie
// ════════════════════════════════════════════════════════════════════
class _ImageSection extends StatelessWidget {
  final Product      product;
  final List<String> images;
  final int          activeIndex;
  final void Function(int) onImageTap;

  const _ImageSection({
    required this.product,
    required this.images,
    required this.activeIndex,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final cs  = Theme.of(context).colorScheme;

    return SizedBox(
      height: 380,
      child: Stack(
        children: [

          // Image principale avec Hero
          Positioned.fill(
            child: Hero(
              tag: 'product-${product.id}',
              child: images.isNotEmpty
                  ? CachedNetworkImage(
                imageUrl:    images[activeIndex],
                fit:         BoxFit.cover,
                placeholder: (_, __) => Shimmer.fromColors(
                  baseColor:      cs.surfaceContainerHigh,
                  highlightColor: cs.surfaceContainer,
                  child:          Container(color: cs.surfaceContainerHigh),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: cs.surfaceContainerHigh,
                  child: Center(child: Icon(Icons.image_outlined, size: 56,
                      color: cs.onSurfaceVariant.withOpacity(0.3))),
                ),
              )
                  : Container(
                color: cs.surfaceContainerHigh,
                child: Center(child: Icon(Icons.image_outlined, size: 56,
                    color: cs.onSurfaceVariant.withOpacity(0.3))),
              ),
            ),
          ),

          // Dégradé bas
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end:   Alignment.bottomCenter,
                  colors: [Colors.transparent, cs.surfaceContainerLowest],
                ),
              ),
            ),
          ),

          // Bouton retour
          Positioned(
            top: top + 12, left: 16,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color:        Colors.black.withOpacity(0.4),
                  borderRadius: AppRadius.smAll,
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 18, color: Colors.white),
              ),
            ),
          ),

          // Bouton favori
          Positioned(
            top: top + 12, right: 16,
            child: _FavoriteButton(),
          ),

          // Miniatures galerie
          if (images.length > 1)
            Positioned(
              bottom: 16, left: 0, right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (i) {
                  final active = i == activeIndex;
                  return GestureDetector(
                    onTap: () => onImageTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width:  active ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color:        active ? AppColors.primary : Colors.white.withOpacity(0.4),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Bouton favori avec animation cœur
// ════════════════════════════════════════════════════════════════════
class _FavoriteButton extends StatefulWidget {
  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  bool _liked = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _liked = !_liked);
      },
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color:        Colors.black.withOpacity(0.4),
          borderRadius: AppRadius.smAll,
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: Icon(
          _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size:  20,
          color: _liked ? AppColors.error : Colors.white,
        ),
      )
          .animate(target: _liked ? 1 : 0)
          .scale(begin: const Offset(1, 1), end: const Offset(1.25, 1.25),
          duration: 150.ms, curve: Curves.easeOut)
          .then()
          .scale(begin: const Offset(1.25, 1.25), end: const Offset(1, 1),
          duration: 100.ms),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Ligne prix
// ════════════════════════════════════════════════════════════════════
class _PriceRow extends StatelessWidget {
  final Product product;
  const _PriceRow({required this.product});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '${product.effectivePrice.toStringAsFixed(0)} F CFA',
          style: AppTypography.priceLarge.copyWith(color: AppColors.primary),
        ),
        if (product.hasDiscount) ...[
          const SizedBox(width: 10),
          Text(
            '${product.price.toStringAsFixed(0)} F',
            style: AppTypography.priceMedium.copyWith(
              color:          cs.onSurfaceVariant,
              decoration:     TextDecoration.lineThrough,
              decorationColor:cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.12),
              borderRadius: AppRadius.pill,
            ),
            child: Text(
              '−${product.discountPct.toStringAsFixed(0)}%',
              style: AppTypography.labelSmall.copyWith(color: AppColors.accent),
            ),
          ),
        ],
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Card infos boutique
// ════════════════════════════════════════════════════════════════════
class _ShopInfoCard extends StatelessWidget {
  final String shopName;
  final String categoryName;
  const _ShopInfoCard({required this.shopName, required this.categoryName});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: AppRadius.lgAll,
        border:       Border.all(color: cs.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color:        AppColors.secondary.withOpacity(0.10),
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(Icons.storefront_outlined, size: 22, color: AppColors.secondary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shopName,
                    style: AppTypography.labelLarge.copyWith(color: cs.onSurface)),
                const SizedBox(height: 2),
                Text(categoryName,
                    style: AppTypography.caption.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant, size: 20),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Sélecteur de quantité
// ════════════════════════════════════════════════════════════════════
class _QuantitySelector extends StatelessWidget {
  final int      quantity;
  final int      max;
  final void Function(int) onChanged;

  const _QuantitySelector({
    required this.quantity,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        // Bouton −
        _QtyButton(
          icon:      Icons.remove_rounded,
          enabled:   quantity > 1,
          onTap:     () => onChanged(quantity - 1),
        ),

        // Valeur
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 150),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: SizedBox(
            key:   ValueKey(quantity),
            width: 56,
            child: Center(
              child: Text(
                '$quantity',
                style: AppTypography.headingMedium.copyWith(color: cs.onSurface),
              ),
            ),
          ),
        ),

        // Bouton +
        _QtyButton(
          icon:    Icons.add_rounded,
          enabled: quantity < max,
          onTap:   () => onChanged(quantity + 1),
        ),

        const SizedBox(width: 16),

        // Info stock restant
        Text(
          '$max en stock',
          style: AppTypography.caption.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData     icon;
  final bool         enabled;
  final VoidCallback onTap;
  const _QtyButton({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: enabled ? () { HapticFeedback.selectionClick(); onTap(); } : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 42, height: 42,
        decoration: BoxDecoration(
          color:        enabled ? cs.surfaceContainer : cs.surfaceContainerHigh,
          borderRadius: AppRadius.smAll,
          border:       Border.all(color: cs.outline),
        ),
        child: Icon(icon, size: 20,
            color: enabled ? cs.onSurface : cs.onSurfaceVariant.withOpacity(0.4)),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Badge stock
// ════════════════════════════════════════════════════════════════════
class _StockBadge extends StatelessWidget {
  final bool inStock;
  final int  qty;
  const _StockBadge({required this.inStock, required this.qty});

  @override
  Widget build(BuildContext context) {
    final color = inStock ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.10),
        borderRadius: AppRadius.pill,
        border:       Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            inStock ? 'En stock ($qty)' : 'Rupture',
            style: AppTypography.labelSmall.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Barre sticky en bas
// ════════════════════════════════════════════════════════════════════
class _StickyBottomBar extends ConsumerStatefulWidget {
  final Product product;
  final int     quantity;
  final double  bottom;

  const _StickyBottomBar({
    required this.product,
    required this.quantity,
    required this.bottom,
  });

  @override
  ConsumerState<_StickyBottomBar> createState() => _StickyBottomBarState();
}

class _StickyBottomBarState extends ConsumerState<_StickyBottomBar> {
  bool _loading = false;
  bool _added   = false;

  Future<void> _addToCart() async {
    if (_loading || !widget.product.isInStock) return;
    HapticFeedback.mediumImpact();
    setState(() => _loading = true);

    try {
      await ref.read(cartProvider.notifier)
          .addItem(widget.product.id, widget.quantity);
    } catch (_) {}

    if (mounted) {
      setState(() { _loading = false; _added = true; });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _added = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs      = Theme.of(context).colorScheme;
    final total   = widget.product.effectivePrice * widget.quantity;
    final enabled = widget.product.isInStock;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, widget.bottom + 14),
      decoration: BoxDecoration(
        color:  cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline, width: 1)),
      ),
      child: Row(
        children: [

          // Total
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total',
                  style: AppTypography.caption.copyWith(color: cs.onSurfaceVariant)),
              Text(
                '${total.toStringAsFixed(0)} F CFA',
                style: AppTypography.priceMedium.copyWith(color: AppColors.primary),
              ),
            ],
          ),

          const SizedBox(width: 20),

          // Bouton Ajouter au panier
          Expanded(
            child: GestureDetector(
              onTap: _addToCart,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 52,
                decoration: BoxDecoration(
                  color: _added
                      ? AppColors.success
                      : enabled
                      ? AppColors.primary
                      : cs.onSurfaceVariant.withOpacity(0.2),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Center(
                  child: _loading
                      ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.black,
                    ),
                  )
                      : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _added
                            ? Icons.check_rounded
                            : Icons.shopping_cart_outlined,
                        size:  18,
                        color: enabled ? Colors.black : Colors.white30,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _added ? 'Ajouté !' : 'Ajouter au panier',
                        style: AppTypography.button.copyWith(
                          color: enabled ? Colors.black : Colors.white30,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}