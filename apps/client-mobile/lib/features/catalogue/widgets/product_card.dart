import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/catalogue_models.dart';

class ProductCard extends StatefulWidget {
  final Product      product;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  const ProductCard({super.key, required this.product, required this.onTap, required this.onAddToCart});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _addedToCart = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100),
        lowerBound: 0.97, upperBound: 1.0, value: 1.0);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _handleAddToCart() async {
    HapticFeedback.mediumImpact();
    widget.onAddToCart();
    setState(() => _addedToCart = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _addedToCart = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs      = Theme.of(context).colorScheme;
    final product = widget.product;

    return GestureDetector(
      onTapDown:   (_) { HapticFeedback.selectionClick(); _ctrl.reverse(); },
      onTapUp:     (_) { _ctrl.forward(); widget.onTap(); },
      onTapCancel: () => _ctrl.forward(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Transform.scale(scale: _ctrl.value, child: child),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: cs.outline, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,  // ← important : ne prend que la hauteur nécessaire
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image (hauteur fixe 140px)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
                child: SizedBox(
                  height: 140,  // ← hauteur fixe, plus de AspectRatio
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      product.primaryImageUrl != null
                          ? CachedNetworkImage(
                        imageUrl: product.primaryImageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _skeleton(cs),
                        errorWidget: (_, __, ___) => _placeholder(cs),
                      )
                          : _placeholder(cs),

                      if (product.hasDiscount)
                        Positioned(
                          top: 10, left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.accent, borderRadius: AppRadius.pill),
                            child: Text(
                              '−${product.discountPct.toStringAsFixed(0)}%',
                              style: AppTypography.labelSmall.copyWith(color: Colors.white),
                            ),
                          ),
                        ),

                      if (!product.isInStock)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black54,
                            child: Center(
                              child: Text(
                                'Rupture',
                                style: AppTypography.labelMedium.copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Infos ── (padding réduit)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.shopName,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.name,
                      style: AppTypography.labelMedium.copyWith(color: cs.onSurface),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (product.hasDiscount)
                                Text(
                                  '${product.price.toStringAsFixed(0)} F',
                                  style: AppTypography.caption.copyWith(
                                    color: cs.onSurfaceVariant,
                                    decoration: TextDecoration.lineThrough,
                                    decorationColor: cs.onSurfaceVariant,
                                  ),
                                ),
                              Text(
                                '${product.effectivePrice.toStringAsFixed(0)} F',
                                style: AppTypography.priceMedium.copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        if (product.isInStock)
                          GestureDetector(
                            onTap: _handleAddToCart,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: _addedToCart ? AppColors.success : AppColors.primary,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Icon(
                                _addedToCart ? Icons.check_rounded : Icons.add_rounded,
                                color: Colors.black,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(ColorScheme cs) => Container(
    color: cs.surfaceContainerHigh,
    child: Center(
      child: Icon(
        Icons.image_outlined,
        size: 36,
        color: cs.onSurfaceVariant.withOpacity(0.4),
      ),
    ),
  );

  Widget _skeleton(ColorScheme cs) => Shimmer.fromColors(
    baseColor: cs.surfaceContainerHigh,
    highlightColor: cs.surfaceContainer,
    child: Container(color: cs.surfaceContainerHigh),
  );
}

// Squelette de carte (adapté à la nouvelle hauteur)
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: cs.surfaceContainerHigh,
      highlightColor: cs.surfaceContainer,
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: AppRadius.lgAll,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Image skeleton
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
              ),
            ),
            // Text skeleton
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 10, width: 60, color: cs.surfaceContainerHigh),
                  const SizedBox(height: 6),
                  Container(height: 12, width: double.infinity, color: cs.surfaceContainerHigh),
                  const SizedBox(height: 4),
                  Container(height: 12, width: 100, color: cs.surfaceContainerHigh),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(height: 18, width: 60, color: cs.surfaceContainerHigh),
                      const Spacer(),
                      Container(width: 32, height: 32, color: cs.surfaceContainerHigh),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}