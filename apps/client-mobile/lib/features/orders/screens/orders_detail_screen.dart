import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/order_models.dart';

// Provider dédié
final orderDetailProvider =
FutureProvider.family<Order, String>((ref, orderId) async {
  final dio = ref.read(dioClientProvider).dio;
  final res = await dio.get(ApiEndpoints.orderDetail(orderId));
  return Order.fromJson(res.data['data'] as Map<String, dynamic>);
});

// Screen
class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs     = Theme.of(context).colorScheme;
    final top    = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final async  = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [

        // Header
        Container(
          padding: EdgeInsets.fromLTRB(20, top + 16, 20, 16),
          color: cs.surfaceContainerLowest,
          child: Row(children: [
            GestureDetector(
              onTap: () => context.canPop() ? context.pop() : context.go('/home'),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: cs.surfaceContainer,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(Icons.arrow_back_rounded,
                    size: 20, color: cs.onSurface),
              ),
            ),
            const SizedBox(width: 16),
            Text('Détail commande',
                style: AppTypography.headingMedium.copyWith(
                    color: cs.onSurface)),
          ]),
        ),

        Divider(color: cs.outline, height: 1),

        // Contenu
        Expanded(child: async.when(
          loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary)),

          error: (e, _) => Center(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.receipt_long_outlined, size: 48,
                  color: cs.onSurfaceVariant.withOpacity(0.4)),
              const SizedBox(height: 16),
              Text('Commande introuvable',
                  style: AppTypography.bodyMedium.copyWith(
                      color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => ref.invalidate(orderDetailProvider(orderId)),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text('Réessayer',
                      style: AppTypography.labelMedium.copyWith(
                          color: AppColors.primary)),
                ),
              ),
            ]),
          )),

          data: (order) => ListView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 32),
            children: [

              // Statut + référence
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainer,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: cs.outline),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#${order.id.substring(0, 8).toUpperCase()}',
                            style: AppTypography.reference.copyWith(
                                color: cs.onSurfaceVariant),
                          ),
                          _StatusBadge(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Icon(order.status.icon, size: 16,
                            color: order.status.color),
                        const SizedBox(width: 8),
                        Text(order.status.label,
                            style: AppTypography.bodySmall.copyWith(
                                color: order.status.color,
                                fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 4),
                      Text(_formatDate(order.createdAt),
                          style: AppTypography.caption.copyWith(
                              color: cs.onSurfaceVariant)),
                    ]),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04),

              const SizedBox(height: 16),

              // Articles
              Text('Articles', style: AppTypography.labelLarge.copyWith(
                  color: cs.onSurface)),
              const SizedBox(height: 12),

              ...order.items.asMap().entries.map((entry) {
                final i    = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Center(child: Text('×${item.quantity}',
                            style: AppTypography.labelMedium.copyWith(
                                color: AppColors.primary))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(item.productName,
                          style: AppTypography.bodyMedium.copyWith(
                              color: cs.onSurface),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 12),
                      Text('${item.subtotal.toStringAsFixed(0)} F',
                          style: AppTypography.priceSmall.copyWith(
                              color: cs.onSurface)),
                    ]),
                  ).animate(delay: (i * 50).ms)
                      .fadeIn(duration: 250.ms)
                      .slideX(begin: 0.04, end: 0),
                );
              }),

              const SizedBox(height: 4),
              Divider(color: cs.outline, height: 24),

              // Total
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
                    color: cs.surfaceContainer,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: cs.outline),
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
          ),
        )),
      ]),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['jan', 'fév', 'mar', 'avr', 'mai', 'jun',
      'jul', 'aoû', 'sep', 'oct', 'nov', 'déc'];
    return '${d.day} ${months[d.month - 1]}. ${d.year}'
        ' à ${d.hour}h${d.minute.toString().padLeft(2, '0')}';
  }
}

// Widgets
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