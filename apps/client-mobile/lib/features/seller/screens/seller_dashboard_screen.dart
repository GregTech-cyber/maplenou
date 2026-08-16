import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../../catalogue/models/catalogue_models.dart';
import '../models/seller_models.dart';
import '../providers/seller_provider.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs        = Theme.of(context).colorScheme;
    final shopState = ref.watch(sellerShopProvider);

    return switch (shopState) {
      ShopLoading() || ShopInitial() => Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: const Center(child: CircularProgressIndicator(
            color: AppColors.primary)),
      ),
      ShopNone()                    => _CreateShopScreen(),
      ShopError(:final message)     => Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: Center(child: Text(message,
            style: AppTypography.bodyMedium.copyWith(
                color: cs.onSurfaceVariant))),
      ),
      ShopLoaded(:final shop)       => _ShopDashboard(shop: shop),
    };
  }
}

class _CreateShopScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<_CreateShopScreen> createState() => _CreateShopScreenState();
}

class _CreateShopScreenState extends ConsumerState<_CreateShopScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool    _loading   = false;
  String? _nameError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final top    = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [
        SizedBox(height: top + 20),
        Container(
          width: 88, height: 88,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary.withOpacity(0.2),
                AppColors.secondary.withOpacity(0.15)],
              begin: Alignment.topLeft,
              end:   Alignment.bottomRight,
            ),
            borderRadius: AppRadius.xlAll,
          ),
          child: const Icon(Icons.storefront_rounded, size: 40,
              color: AppColors.primary),
        ).animate().scale(begin: const Offset(0.7, 0.7),
            duration: 400.ms, curve: Curves.easeOutBack),

        const SizedBox(height: 24),
        Text('Créez votre boutique',
            style: AppTypography.displaySmall.copyWith(color: cs.onSurface))
            .animate(delay: 80.ms).fadeIn().slideY(begin: 0.1, end: 0),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            'Votre boutique sera visible après validation\npar notre équipe.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
                color: cs.onSurfaceVariant),
          ),
        ).animate(delay: 120.ms).fadeIn(),

        const SizedBox(height: 40),
        Expanded(child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 24),
          child: Column(children: [
            MknTextField(
              label:          'Nom de la boutique',
              hint:           'Ex: Élégance Lomé',
              controller:     _nameCtrl,
              errorText:      _nameError,
              prefixIcon:     Icon(Icons.storefront_outlined, size: 18,
                  color: cs.onSurfaceVariant),
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: 16),
            MknTextField(
              label:          'Description (optionnel)',
              hint:           'Décrivez votre boutique en quelques mots',
              controller:     _descCtrl,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 32),
            MknButton(
              label:     'Créer ma boutique',
              isLoading: _loading,
              onTap:     _submit,
              icon: Icon(Icons.rocket_launch_outlined, size: 16,
                  color: Colors.black),
            ),
          ]),
        )),
      ]),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Le nom est obligatoire');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(sellerShopProvider.notifier).create(
        ShopRequest(
          name:        name,
          description: _descCtrl.text.trim().isEmpty
              ? null : _descCtrl.text.trim(),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur lors de la création.',
              style: AppTypography.bodySmall),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _ShopDashboard extends ConsumerStatefulWidget {
  const _ShopDashboard({required SellerShop shop});

  @override
  ConsumerState<_ShopDashboard> createState() => _ShopDashboardState();
}

class _ShopDashboardState extends ConsumerState<_ShopDashboard> {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final productsState = ref.watch(sellerProductsProvider);
    final shopState = ref.watch(sellerShopProvider);

    if (shopState is! ShopLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final shop = shopState.shop;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,

      floatingActionButton: shop.status == ShopStatus.approved
          ? FloatingActionButton.extended(
        onPressed: () =>
            context.push('/seller/product/new', extra: shop.id),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded),
        label: Text('Ajouter', style: AppTypography.button),
      )
          : null,

      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(sellerShopProvider.notifier).fetch();
          await ref.read(sellerProductsProvider.notifier).fetch(refresh: true);
        },
        child: CustomScrollView(slivers: [
          // Header boutique
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, top + 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo + nom + statut + bouton éditer
                  Row(children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.smAll,
                        color: cs.surfaceContainerHigh,
                        border: Border.all(color: cs.outline),
                      ),
                      child: shop.logoUrl != null
                          ? ClipRRect(
                          borderRadius: AppRadius.smAll,
                          child: CachedNetworkImage(
                              imageUrl: shop.logoUrl!, fit: BoxFit.cover))
                          : Icon(Icons.storefront_rounded,
                          size: 28, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shop.name,
                              style: AppTypography.headingMedium.copyWith(
                                  color: cs.onSurface)),
                          const SizedBox(height: 4),
                          _StatusBadge(status: shop.status),
                        ],
                      ),
                    ),
                    // Bouton éditer (toujours visible)
                    IconButton(
                      icon: Icon(Icons.edit_outlined,
                          size: 20, color: cs.onSurfaceVariant),
                      onPressed: () => _showEditSheet(context, ref),
                    ),
                  ]).animate().fadeIn(duration: 350.ms),
                  const SizedBox(height: 20),

                  // Bannière contextuelle selon statut
                  _StatusBanner(
                    shop: shop,
                    onRetry: () =>
                        ref.read(sellerShopProvider.notifier).fetch(),
                  ),

                  // KPIs (uniquement si approuvée ou suspendue)
                  if (shop.status == ShopStatus.approved ||
                      shop.status == ShopStatus.suspended) ...[
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(
                        child: _KpiCard(
                          label: 'Produits',
                          value: '${shop.productCount}',
                          icon: Icons.inventory_2_outlined,
                          color: AppColors.secondary,
                          cs: cs,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _KpiCard(
                          label: 'Commandes',
                          value: '${shop.orderCount}',
                          icon: Icons.receipt_long_outlined,
                          color: AppColors.primary,
                          cs: cs,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _KpiCard(
                          label: 'Revenus',
                          value:
                          '${(shop.totalRevenue / 1000).toStringAsFixed(0)}k F',
                          icon: Icons.trending_up_rounded,
                          color: AppColors.success,
                          cs: cs,
                        ),
                      ),
                    ]).animate(delay: 80.ms).fadeIn().slideY(begin: 0.05, end: 0),
                  ],

                  // Titre produits (uniquement si approuvée)
                  if (shop.status == ShopStatus.approved) ...[
                    const SizedBox(height: 24),
                    Divider(color: cs.outline, height: 1),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                        child: Text('Mes produits',
                            style: AppTypography.headingSmall.copyWith(
                                color: cs.onSurface)),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(sellerProductsProvider.notifier)
                            .fetch(refresh: true),
                        child: Text('Actualiser',
                            style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary)),
                      ),
                    ]),
                    const SizedBox(height: 12),
                  ] else
                    const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Liste produits (approuvée uniquement)
          if (shop.status == ShopStatus.approved)
            switch (productsState) {
              SellerProductsLoading() => SliverList(
                delegate: SliverChildBuilderDelegate(
                      (_, i) => _ProductRowSkeleton(cs: cs),
                  childCount: 5,
                ),
              ),
              SellerProductsError(:final message) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Text(message,
                        style: AppTypography.bodySmall.copyWith(
                            color: cs.onSurfaceVariant)),
                  ),
                ),
              ),
              SellerProductsLoaded(:final products)
              when products.isEmpty =>
                  SliverToBoxAdapter(
                    child: _EmptyProducts(cs: cs, shopId: shop.id),
                  ),
              SellerProductsLoaded(:final products) => SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _SellerProductRow(
                      product: products[i],
                      onEdit: () => context.push(
                          '/seller/product/${products[i].id}',
                          extra: {
                            'shopId': shop.id,
                            'product': products[i]
                          }),
                      onDelete: () =>
                          _confirmDelete(ctx, ref, products[i].id),
                    ).animate(delay: (i * 40).ms)
                        .fadeIn(duration: 280.ms)
                        .slideX(begin: 0.03, end: 0),
                    childCount: products.length,
                  ),
                ),
              ),
              _ => const SliverToBoxAdapter(child: SizedBox.shrink()),
            }
          else
            const SliverToBoxAdapter(child: SizedBox.shrink()),
        ]),
      ),
    );
  }

  void _showEditSheet(BuildContext context, WidgetRef ref) {
    final shopState = ref.read(sellerShopProvider);
    if (shopState is! ShopLoaded) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditShopSheet(shop: shopState.shop, ref: ref),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, String id) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(20, 8, 20,
            MediaQuery.paddingOf(context).bottom + 24),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: cs.onSurfaceVariant.withOpacity(0.35),
                  borderRadius: AppRadius.pill),
            ),
          ),
          const SizedBox(height: 24),
          Icon(Icons.delete_outline_rounded, size: 40, color: AppColors.error),
          const SizedBox(height: 12),
          Text('Supprimer ce produit ?',
              style:
              AppTypography.headingSmall.copyWith(color: cs.onSurface)),
          const SizedBox(height: 8),
          Text('Cette action est irréversible.',
              style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurfaceVariant)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: AppRadius.mdAll),
                  child: Center(
                    child: Text('Annuler',
                        style: AppTypography.button.copyWith(
                            color: cs.onSurface)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  ref
                      .read(sellerProductsProvider.notifier)
                      .deleteProduct(id);
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                      color: AppColors.error, borderRadius: AppRadius.mdAll),
                  child: Center(
                    child: Text('Supprimer',
                        style: AppTypography.button.copyWith(
                            color: Colors.white)),
                  ),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final SellerShop   shop;
  final VoidCallback onRetry;
  const _StatusBanner({required this.shop, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return switch (shop.status) {
      ShopStatus.pending   => _BannerPending(),
      ShopStatus.approved    => _BannerActive(),
      ShopStatus.suspended => _BannerSuspended(onRetry: onRetry),
      ShopStatus.rejected  => _BannerRejected(onRetry: onRetry),
    };
  }
}

// En attente de validation
class _BannerPending extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon:  Icons.hourglass_top_rounded,
      color: AppColors.warning,
      title: 'Validation en cours',
      body:  'Notre équipe examine votre boutique. '
          'Vous recevrez une notification dès qu\'elle sera approuvée. '
          'Cela prend généralement moins de 24h.',
      action: null,
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04, end: 0);
  }
}

// Active
class _BannerActive extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon:  Icons.check_circle_outline_rounded,
      color: AppColors.success,
      title: 'Boutique active',
      body:  'Votre boutique est visible par tous les acheteurs. '
          'Ajoutez des produits pour commencer à vendre.',
      action: null,
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04, end: 0);
  }
}

// Suspendue
class _BannerSuspended extends StatelessWidget {
  final VoidCallback onRetry;
  const _BannerSuspended({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon:  Icons.pause_circle_outline_rounded,
      color: AppColors.error,
      title: 'Boutique suspendue',
      body:  'Votre boutique a été suspendue par notre équipe. '
          'Vos produits ne sont plus visibles. '
          'Contactez le support pour en savoir plus.',
      action: _BannerAction(
        label:    'Contacter le support',
        icon:     Icons.support_agent_rounded,
        color:    AppColors.error,
        onTap:    () {/* Ouvrir email / chat support */},
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04, end: 0);
  }
}

// Rejetée
class _BannerRejected extends StatelessWidget {
  final VoidCallback onRetry;
  const _BannerRejected({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon:  Icons.cancel_outlined,
      color: AppColors.error,
      title: 'Boutique rejetée',
      body:  'Votre demande n\'a pas été approuvée. '
          'Vous pouvez modifier les informations de votre boutique '
          'et soumettre une nouvelle demande.',
      action: _BannerAction(
        label:  'Soumettre à nouveau',
        icon:   Icons.refresh_rounded,
        color:  AppColors.primary,
        onTap:  onRetry,
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.04, end: 0);
  }
}

// Widget banner générique
class _BannerAction {
  final String     label;
  final IconData   icon;
  final Color      color;
  final VoidCallback onTap;
  const _BannerAction({
    required this.label, required this.icon,
    required this.color, required this.onTap,
  });
}

class _Banner extends StatelessWidget {
  final IconData      icon;
  final Color         color;
  final String        title;
  final String        body;
  final _BannerAction? action;
  const _Banner({
    required this.icon,  required this.color,
    required this.title, required this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.08),
        borderRadius: AppRadius.smAll,
        border:       Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTypography.labelLarge.copyWith(color: color)),
                const SizedBox(height: 4),
                Text(body,
                    style: AppTypography.bodySmall.copyWith(
                      color: color.withOpacity(0.85),
                      height: 1.5,
                    )),
              ],
            )),
          ]),
          if (action != null) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                action!.onTap();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color:        action!.color.withOpacity(0.12),
                  borderRadius: AppRadius.pill,
                  border:       Border.all(
                      color: action!.color.withOpacity(0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(action!.icon, size: 14, color: action!.color),
                  const SizedBox(width: 8),
                  Text(action!.label,
                      style: AppTypography.labelSmall.copyWith(
                          color: action!.color)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Badge statut
class _StatusBadge extends StatelessWidget {
  final ShopStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color:        status.color.withOpacity(0.12),
        borderRadius: AppRadius.pill,
      ),
      child: Text(status.label,
          style: AppTypography.labelSmall.copyWith(
              color: status.color)),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final ColorScheme cs;
  const _KpiCard({
    required this.label, required this.value,
    required this.icon,  required this.color, required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border:       Border.all(color: cs.outline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color:        color.withOpacity(0.12),
            borderRadius: AppRadius.xsAll,
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(height: 10),
        Text(value, style: AppTypography.priceMedium.copyWith(
            color: cs.onSurface)),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.caption.copyWith(
            color: cs.onSurfaceVariant)),
      ]),
    );
  }
}

class _SellerProductRow extends StatelessWidget {
  final Product      product;
  final VoidCallback onEdit, onDelete;
  const _SellerProductRow({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border:       Border.all(color: cs.outline),
      ),
      child: Row(children: [
        ClipRRect(
          borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(AppRadius.sm)),
          child: SizedBox(
            width: 72, height: 72,
            child: product.primaryImageUrl != null
                ? CachedNetworkImage(
                imageUrl: product.primaryImageUrl!, fit: BoxFit.cover)
                : Container(
                color: cs.surfaceContainerHigh,
                child: Icon(Icons.image_outlined, size: 24,
                    color: cs.onSurfaceVariant.withOpacity(0.4))),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name,
                  style: AppTypography.labelLarge.copyWith(
                      color: cs.onSurface),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text('${product.effectivePrice.toStringAsFixed(0)} FCFA',
                  style: AppTypography.priceSmall.copyWith(
                      color: AppColors.primary)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(
                  product.isInStock
                      ? Icons.check_circle_outline_rounded
                      : Icons.error_outline_rounded,
                  size: 12,
                  color: product.isInStock
                      ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 4),
                Text(
                  product.isInStock
                      ? '${product.stockQuantity} en stock'
                      : 'Rupture',
                  style: AppTypography.caption.copyWith(
                    color: product.isInStock
                        ? AppColors.success : AppColors.error,
                  ),
                ),
              ]),
            ],
          ),
        )),
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
            icon: Icon(Icons.edit_outlined, size: 18,
                color: cs.onSurfaceVariant),
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                size: 18, color: AppColors.error),
            onPressed: onDelete,
          ),
        ]),
      ]),
    );
  }
}

class _ProductRowSkeleton extends StatelessWidget {
  final ColorScheme cs;
  const _ProductRowSkeleton({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      height: 72,
      decoration: BoxDecoration(
        color:        cs.surfaceContainerHigh,
        borderRadius: AppRadius.smAll,
      ),
    ).animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1200.ms,
        color: cs.surfaceContainerHighest.withOpacity(0.6));
  }
}

class _EmptyProducts extends StatelessWidget {
  final ColorScheme cs;
  final String      shopId;
  const _EmptyProducts({required this.cs, required this.shopId});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
              color: cs.surfaceContainer, shape: BoxShape.circle),
          child: Icon(Icons.inventory_2_outlined, size: 32,
              color: cs.onSurfaceVariant.withOpacity(0.4)),
        ),
        const SizedBox(height: 16),
        Text('Aucun produit',
            style: AppTypography.headingSmall.copyWith(
                color: cs.onSurface)),
        const SizedBox(height: 8),
        Text('Ajoutez votre premier produit\navec le bouton + ci-dessous.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
                color: cs.onSurfaceVariant)),
      ]).animate().fadeIn(duration: 400.ms),
    );
  }
}

class _EditShopSheet extends StatefulWidget {
  final SellerShop shop;
  final WidgetRef  ref;
  const _EditShopSheet({required this.shop, required this.ref});

  @override
  State<_EditShopSheet> createState() => _EditShopSheetState();
}

class _EditShopSheetState extends State<_EditShopSheet> {
  late final _nameCtrl =
  TextEditingController(text: widget.shop.name);
  late final _descCtrl =
  TextEditingController(text: widget.shop.description ?? '');
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 24),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 36, height: 4,
              decoration: BoxDecoration(
                  color: cs.onSurfaceVariant.withOpacity(0.35),
                  borderRadius: AppRadius.pill))),
          const SizedBox(height: 20),
          Text('Modifier la boutique',
              style: AppTypography.headingSmall.copyWith(
                  color: cs.onSurface)),
          const SizedBox(height: 20),
          MknTextField(
            label:          'Nom',
            controller:     _nameCtrl,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          MknTextField(
            label:          'Description',
            controller:     _descCtrl,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 24),
          MknButton(
            label:     'Enregistrer',
            isLoading: _loading,
            onTap:     _save,
          ),
        ]),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _loading = true);
    try {
      await widget.ref.read(sellerShopProvider.notifier).update(
        widget.shop.id,
        ShopRequest(
          name:        name,
          description: _descCtrl.text.trim().isEmpty
              ? null : _descCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur lors de la mise à jour.',
              style: AppTypography.bodySmall),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}