import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/order_models.dart';
import '../providers/order_provider.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  OrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final cs  = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final state = ref.watch(ordersProvider);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [
        // Header
        Container(
          padding: EdgeInsets.fromLTRB(20, top + 20, 20, 0),
          color: cs.surfaceContainerLowest,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mes commandes',
                style: AppTypography.displaySmall.copyWith(color: cs.onSurface)),
            const SizedBox(height: 16),
            // Filtres statut
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _FilterChip(
                  label: 'Toutes',
                  selected: _filter == null,
                  onTap: () => _setFilter(null),
                  cs: cs,
                ),
                const SizedBox(width: 8),
                ...OrderStatus.values.map((s) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterChip(
                    label: s.label,
                    selected: _filter == s,
                    color: s.color,
                    onTap: () => _setFilter(s),
                    cs: cs,
                  ),
                )),
              ]),
            ),
            const SizedBox(height: 16),
            Divider(color: cs.outline, height: 1),
          ]),
        ),

        // Contenu
        Expanded(child: switch (state) {
          OrdersLoading() => const Center(
              child: CircularProgressIndicator(color: AppColors.primary)),

          OrdersError(:final message) => _ErrorView(message: message,
              onRetry: () => ref.read(ordersProvider.notifier).fetch(refresh: true)),

          OrdersLoaded(:final orders) when orders.isEmpty => _EmptyView(cs: cs),

          OrdersLoaded(:final orders, :final hasMore) => RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: cs.surfaceContainer,
            onRefresh: () => ref.read(ordersProvider.notifier).fetch(refresh: true),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: orders.length + (hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                if (i == orders.length) {
                  // Load more trigger
                  ref.read(ordersProvider.notifier).fetch();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary)),
                  );
                }
                return _OrderCard(order: orders[i], cs: cs)
                    .animate(delay: (i * 40).ms)
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.04, end: 0);
              },
            ),
          ),

          _ => const SizedBox.shrink(),
        }),
      ]),
    );
  }

  void _setFilter(OrderStatus? s) {
    setState(() => _filter = s);
    ref.read(ordersProvider.notifier).filterByStatus(
        s == null ? null : s.name.toUpperCase());
  }
}

// Carte commande
class _OrderCard extends StatelessWidget {
  final Order order;
  final ColorScheme cs;
  const _OrderCard({required this.order, required this.cs});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: cs.outline, width: 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Ligne principale
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              // Icône statut
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: order.status.color.withOpacity(0.12),
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(order.status.icon, size: 20,
                    color: order.status.color),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Commande #${order.id.substring(0, 8).toUpperCase()}',
                      style: AppTypography.labelLarge.copyWith(
                          color: cs.onSurface)),
                  const SizedBox(height: 2),
                  Text(_formatDate(order.createdAt),
                      style: AppTypography.caption.copyWith(
                          color: cs.onSurfaceVariant)),
                ],
              )),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${order.totalAmount.toStringAsFixed(0)} FCFA',
                    style: AppTypography.priceMedium.copyWith(
                        color: cs.onSurface)),
                const SizedBox(height: 4),
                _StatusBadge(status: order.status),
              ]),
            ]),
          ),

          // Articles (résumé)
          if (order.items.isNotEmpty) ...[
            Divider(color: cs.outline, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Text(
                order.items.length == 1
                    ? order.items.first.productName
                    : '${order.items.first.productName} + ${order.items.length - 1} autre(s)',
                style: AppTypography.bodySmall.copyWith(
                    color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ]),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderDetailSheet(order: order),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['jan', 'fév', 'mar', 'avr', 'mai', 'jun',
      'jul', 'aoû', 'sep', 'oct', 'nov', 'déc'];
    return '${d.day} ${months[d.month - 1]}. ${d.year}';
  }
}

// Détail commande (bottom sheet)
class _OrderDetailSheet extends StatelessWidget {
  final Order order;
  const _OrderDetailSheet({required this.order});

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      builder: (_, ctrl) => Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(children: [
          // Handle
          const SizedBox(height: 12),
          Center(child: Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: cs.onSurfaceVariant.withOpacity(0.35),
              borderRadius: AppRadius.pill,
            ),
          )),
          const SizedBox(height: 20),

          // Contenu scrollable
          Expanded(child: ListView(
            controller: ctrl,
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 24),
            children: [
              // En-tête
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text('Détail commande',
                    style: AppTypography.headingMedium.copyWith(
                        color: cs.onSurface))),
                _StatusBadge(status: order.status),
              ]),
              const SizedBox(height: 4),
              Text('#${order.id.substring(0, 8).toUpperCase()}',
                  style: AppTypography.reference.copyWith(
                      color: cs.onSurfaceVariant)),
              const SizedBox(height: 24),

              // Articles
              Text('Articles', style: AppTypography.labelLarge.copyWith(
                  color: cs.onSurface)),
              const SizedBox(height: 12),
              ...order.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Center(child: Text('×${item.quantity}',
                        style: AppTypography.labelMedium.copyWith(
                            color: cs.onSurface))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.productName,
                      style: AppTypography.bodyMedium.copyWith(
                          color: cs.onSurface),
                      maxLines: 2)),
                  const SizedBox(width: 12),
                  Text('${item.subtotal.toStringAsFixed(0)} F',
                      style: AppTypography.priceSmall.copyWith(
                          color: cs.onSurface)),
                ]),
              )),

              Divider(color: cs.outline, height: 24),

              // Total
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Total', style: AppTypography.labelLarge.copyWith(
                    color: cs.onSurface)),
                Text('${order.totalAmount.toStringAsFixed(0)} FCFA',
                    style: AppTypography.priceLarge.copyWith(
                        color: AppColors.primary)),
              ]),

              // Adresse
              if (order.addressCity.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Livraison', style: AppTypography.labelLarge.copyWith(
                    color: cs.onSurface)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Row(children: [
                    Icon(Icons.location_on_outlined, size: 16,
                        color: cs.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Expanded(child: Text(order.addressCity,
                        style: AppTypography.bodySmall.copyWith(
                            color: cs.onSurfaceVariant))),
                  ]),
                ),
              ],
            ],
          )),
        ]),
      ),
    );
  }
}

// Widgets helper
class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.12),
        borderRadius: AppRadius.pill,
      ),
      child: Text(status.label,
          style: AppTypography.labelSmall.copyWith(color: status.color)),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;
  final ColorScheme cs;
  const _FilterChip({
    required this.label, required this.selected,
    this.color, required this.onTap, required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor.withOpacity(0.12) : cs.surfaceContainer,
          borderRadius: AppRadius.pill,
          border: Border.all(
            color: selected ? activeColor : cs.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(label,
            style: AppTypography.labelSmall.copyWith(
                color: selected ? activeColor : cs.onSurfaceVariant)),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final ColorScheme cs;
  const _EmptyView({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.receipt_long_outlined, size: 36,
            color: cs.onSurfaceVariant.withOpacity(0.5)),
      ),
      const SizedBox(height: 20),
      Text('Aucune commande', style: AppTypography.headingSmall.copyWith(
          color: cs.onSurface)),
      const SizedBox(height: 8),
      Text('Vos commandes apparaîtront ici.',
          style: AppTypography.bodySmall.copyWith(color: cs.onSurfaceVariant)),
    ]).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)));
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.wifi_off_rounded, size: 48,
            color: cs.onSurfaceVariant.withOpacity(0.4)),
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
                color: cs.onSurfaceVariant)),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: onRetry,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: AppRadius.pill,
            ),
            child: Text('Réessayer', style: AppTypography.labelMedium.copyWith(
                color: AppColors.primary)),
          ),
        ),
      ]),
    ));
  }
}