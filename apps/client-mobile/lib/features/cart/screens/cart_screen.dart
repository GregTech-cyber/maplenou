import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplenou/core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/cart_models.dart';
import '../providers/cart_provider.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs    = Theme.of(context).colorScheme;
    final state = ref.watch(cartProvider);
    final top   = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: switch (state) {
        CartLoading() => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),

        CartError(:final message) => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.error_outline, size: 48,
                  color: cs.onSurfaceVariant.withOpacity(0.4)),
              const SizedBox(height: 12),
              Text(message, style: AppTypography.bodyMedium.copyWith(
                  color: cs.onSurfaceVariant)),
            ])),

        CartLoaded(:final cart) when cart.isEmpty => _EmptyCart(top: top),

        CartLoaded(:final cart) => Stack(children: [
          CustomScrollView(slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, top + 20, 20, 20),
                child: Row(children: [
                  Expanded(child: Text('Mon panier',
                      style: AppTypography.displaySmall.copyWith(color: cs.onSurface))),
                  TextButton(
                    onPressed: () => _confirmClear(context, ref),
                    child: Text('Vider',
                        style: AppTypography.labelMedium.copyWith(color: cs.error)),
                  ),
                ]),
              ),
            ),

            // Liste articles
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (_, i) => _CartItemTile(
                    item:     cart.items[i],
                    onRemove: () => ref.read(cartProvider.notifier).removeItem(cart.items[i].id),
                    onQtyChange: (qty) => ref.read(cartProvider.notifier)
                        .updateQuantity(cart.items[i].id, qty),
                  ).animate(delay: (i * 50).ms).fadeIn(duration: 300.ms)
                      .slideX(begin: 0.05, end: 0),
                  childCount: cart.items.length,
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 140)),
          ]),

          // Récap + bouton commander
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _CheckoutBar(cart: cart),
          ),
        ]),

        _ => const SizedBox.shrink(),
      },
    );
  }

  void _confirmClear(BuildContext ctx, WidgetRef ref) {
    showModalBottomSheet(
      context: ctx,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('Vider le panier ?',
                style: AppTypography.headingSmall.copyWith(
                    color: Theme.of(ctx).colorScheme.onSurface)),
            const SizedBox(height: 8),
            Text('Tous les articles seront supprimés.',
                style: AppTypography.bodySmall.copyWith(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(ctx).colorScheme.outline),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Center(child: Text('Annuler',
                        style: AppTypography.button.copyWith(
                            color: Theme.of(ctx).colorScheme.onSurface))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(cartProvider.notifier).clear();
                  },
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Center(child: Text('Vider',
                        style: AppTypography.button.copyWith(color: Colors.white))),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ── Article du panier ────────────────────────────────────────────────
class _CartItemTile extends StatelessWidget {
  final CartItem       item;
  final VoidCallback   onRemove;
  final void Function(int) onQtyChange;

  const _CartItemTile({
    required this.item,
    required this.onRemove,
    required this.onQtyChange,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dismissible(
      key:        Key(item.id),
      direction:  DismissDirection.endToStart,
      onDismissed:(_) { HapticFeedback.mediumImpact(); onRemove(); },
      background: Container(
        alignment: Alignment.centerRight,
        padding:   const EdgeInsets.only(right: 20),
        margin:    const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.12),
          borderRadius: AppRadius.lgAll,
        ),
        child: Icon(Icons.delete_outline_rounded, color: AppColors.error),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: cs.outline),
        ),
        child: Row(children: [
          // Image
          ClipRRect(
            borderRadius: AppRadius.smAll,
            child: SizedBox(
              width: 70, height: 70,
              child: item.productImageUrl != null
                  ? CachedNetworkImage(
                  imageUrl: item.productImageUrl!, fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => _imgPlaceholder(cs))
                  : _imgPlaceholder(cs),
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName,
                    style: AppTypography.labelLarge.copyWith(color: cs.onSurface),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(item.shopName,
                    style: AppTypography.caption.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                Row(children: [
                  Text('${item.unitPrice.toStringAsFixed(0)} F',
                      style: AppTypography.priceSmall.copyWith(color: AppColors.primary)),
                  const Spacer(),
                  // Sélecteur quantité compact
                  _CompactQty(
                    qty:       item.quantity,
                    onMinus:   item.quantity > 1 ? () => onQtyChange(item.quantity - 1) : null,
                    onPlus:    () => onQtyChange(item.quantity + 1),
                  ),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _imgPlaceholder(ColorScheme cs) => Container(
      color: cs.surfaceContainerHigh,
      child: Icon(Icons.image_outlined, color: cs.onSurfaceVariant.withOpacity(0.4), size: 28));
}

// ── Quantité compacte inline ─────────────────────────────────────────
class _CompactQty extends StatelessWidget {
  final int          qty;
  final VoidCallback? onMinus;
  final VoidCallback  onPlus;
  const _CompactQty({required this.qty, required this.onMinus, required this.onPlus});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: cs.outline),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(Icons.remove_rounded, onMinus, cs),
        SizedBox(
          width: 30,
          child: Center(child: Text('$qty',
              style: AppTypography.labelMedium.copyWith(color: cs.onSurface))),
        ),
        _btn(Icons.add_rounded, onPlus, cs),
      ]),
    );
  }

  Widget _btn(IconData icon, VoidCallback? onTap, ColorScheme cs) =>
      GestureDetector(
        onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          width: 32, height: 32,
          child: Icon(icon, size: 16,
              color: onTap == null ? cs.onSurfaceVariant.withOpacity(0.3) : cs.onSurface),
        ),
      );
}

// ── Barre checkout ───────────────────────────────────────────────────
class _CheckoutBar extends StatelessWidget {
  final Cart cart;
  const _CheckoutBar({required this.cart});

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottom + 16),
      decoration: BoxDecoration(
        color:  cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Résumé
          Row(children: [
            Text('${cart.count} article${cart.count > 1 ? 's' : ''}',
                style: AppTypography.bodySmall.copyWith(color: cs.onSurfaceVariant)),
            const Spacer(),
            Text('${cart.total.toStringAsFixed(0)} F CFA',
                style: AppTypography.priceMedium.copyWith(color: AppColors.primary)),
          ]),
          const SizedBox(height: 12),
          // Bouton commander
          GestureDetector(
            onTap: () => context.push(AppRoutes.checkout),
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                  color: AppColors.primary, borderRadius: AppRadius.mdAll),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, size: 18, color: Colors.black),
                    const SizedBox(width: 6),
                    Text('Commander maintenant',
                        style: AppTypography.button.copyWith(color: Colors.black)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Panier vide ──────────────────────────────────────────────────────
class _EmptyCart extends StatelessWidget {
  final double top;
  const _EmptyCart({required this.top});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88, height: 88,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: AppRadius.xlAll,
              ),
              child: Icon(Icons.shopping_cart_outlined, size: 40,
                  color: AppColors.primary.withOpacity(0.6)),
            ).animate().scale(begin: const Offset(0.8, 0.8), duration: 400.ms,
                curve: Curves.easeOutBack),
            const SizedBox(height: 20),
            Text('Votre panier est vide',
                style: AppTypography.headingSmall.copyWith(color: cs.onSurface))
                .animate(delay: 100.ms).fadeIn().slideY(begin: 0.2, end: 0),
            const SizedBox(height: 8),
            Text('Parcourez le catalogue et ajoutez des produits.',
                style: AppTypography.bodySmall.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center)
                .animate(delay: 150.ms).fadeIn(),
          ],
        ),
      ),
    );
  }
}