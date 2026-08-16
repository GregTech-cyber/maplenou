import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/notification_models.dart';
import '../providers/notification_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs         = Theme.of(context).colorScheme;
    final top        = MediaQuery.paddingOf(context).top;
    final state      = ref.watch(notificationsProvider);
    final unread     = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [

        // Header
        Container(
          padding: EdgeInsets.fromLTRB(20, top + 20, 12, 16),
          color: cs.surfaceContainerLowest,
          child: Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notifications',
                    style: AppTypography.displaySmall.copyWith(
                        color: cs.onSurface)),
                if (unread > 0) ...[
                  const SizedBox(height: 4),
                  Text('$unread non lue${unread > 1 ? 's' : ''}',
                      style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary)),
                ],
              ],
            )),
            // Bouton tout marquer comme lu
            if (unread > 0)
              TextButton.icon(
                onPressed: () =>
                    ref.read(notificationsProvider.notifier).markAllRead(),
                icon: Icon(Icons.done_all_rounded, size: 16,
                    color: AppColors.primary),
                label: Text('Tout lire',
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                ),
              ),
          ]),
        ),
        Divider(color: cs.outline, height: 1),

        // Contenu
        Expanded(child: switch (state) {
          NotificationsLoading() => _SkeletonList(),

          NotificationsError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref
                .read(notificationsProvider.notifier)
                .fetch(refresh: true),
          ),

          NotificationsLoaded(:final items) when items.isEmpty =>
              _EmptyView(cs: cs),

          NotificationsLoaded(:final items, :final hasMore) =>
              RefreshIndicator(
                color: AppColors.primary,
                backgroundColor: cs.surfaceContainer,
                onRefresh: () => ref
                    .read(notificationsProvider.notifier)
                    .fetch(refresh: true),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: items.length + (hasMore ? 1 : 0),
                  separatorBuilder: (_, __) =>
                      Divider(color: cs.outline, height: 1,
                          indent: 72, endIndent: 20),
                  itemBuilder: (ctx, i) {
                    if (i == items.length) {
                      ref.read(notificationsProvider.notifier).fetch();
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary)),
                      );
                    }
                    return _NotificationTile(
                      notification: items[i],
                      onTap: () => ref
                          .read(notificationsProvider.notifier)
                          .markRead(items[i].id),
                    ).animate(delay: (i * 30).ms)
                        .fadeIn(duration: 280.ms)
                        .slideX(begin: 0.03, end: 0);
                  },
                ),
              ),

          _ => const SizedBox.shrink(),
        }),
      ]),
    );
  }
}

// Tuile notification
class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback    onTap;
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs      = Theme.of(context).colorScheme;
    final isUnread = !notification.isRead;

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: isUnread
            ? notification.type.color.withOpacity(0.04)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Icône type
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: notification.type.color.withOpacity(0.12),
              borderRadius: AppRadius.smAll,
            ),
            child: Stack(children: [
              Center(child: Icon(notification.type.icon, size: 20,
                  color: notification.type.color)),
              // Pastille non-lu
              if (isUnread)
                Positioned(
                  top: 6, right: 6,
                  child: Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: cs.surfaceContainerLowest, width: 1.5),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 14),

          // Texte
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(notification.title,
                    style: AppTypography.labelLarge.copyWith(
                      color: cs.onSurface,
                      fontWeight: isUnread
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Text(_timeAgo(notification.createdAt),
                    style: AppTypography.caption.copyWith(
                        color: cs.onSurfaceVariant)),
              ]),
              const SizedBox(height: 4),
              Text(notification.body,
                  style: AppTypography.bodySmall.copyWith(
                    color: isUnread
                        ? cs.onSurface
                        : cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              // Badge type
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: notification.type.color.withOpacity(0.10),
                  borderRadius: AppRadius.pill,
                ),
                child: Text(notification.type.label,
                    style: AppTypography.caption.copyWith(
                        color: notification.type.color)),
              ),
            ],
          )),
        ]),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1)  return 'maintenant';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24)   return '${diff.inHours}h';
    if (diff.inDays < 7)     return '${diff.inDays}j';
    return '${(diff.inDays / 7).floor()}sem';
  }
}

// Skeleton loading
class _SkeletonList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 7,
      separatorBuilder: (_, __) =>
          Divider(color: cs.outline, height: 1, indent: 72, endIndent: 20),
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 44, height: 44,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: AppRadius.smAll,
              )),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 13, width: double.infinity,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: AppRadius.pill,
                  )),
              const SizedBox(height: 8),
              Container(height: 11, width: 200,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: AppRadius.pill,
                  )),
            ],
          )),
        ]),
      ).animate(onPlay: (c) => c.repeat())
          .shimmer(duration: 1200.ms,
          color: cs.surfaceContainerHighest.withOpacity(0.6)),
    );
  }
}

// Vue vide
class _EmptyView extends StatelessWidget {
  final ColorScheme cs;
  const _EmptyView({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.notifications_none_rounded, size: 36,
              color: cs.onSurfaceVariant.withOpacity(0.4)),
        ),
        const SizedBox(height: 20),
        Text('Aucune notification',
            style: AppTypography.headingSmall.copyWith(
                color: cs.onSurface)),
        const SizedBox(height: 8),
        Text('Vous serez notifié de vos commandes\net promotions ici.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
                color: cs.onSurfaceVariant)),
      ],
    ).animate().fadeIn(duration: 400.ms).scale(
        begin: const Offset(0.95, 0.95)));
  }
}

// Vue erreur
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
            style: AppTypography.bodySmall.copyWith(
                color: cs.onSurfaceVariant)),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: onRetry,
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
    ));
  }
}