import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../main.dart' show themeModeProvider;


class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs       = Theme.of(context).colorScheme;
    final top      = MediaQuery.paddingOf(context).top;
    final authState = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark    = themeMode == ThemeMode.dark;

    final user = authState is AuthSuccess ? authState.user : null;
    final initials = user != null
        ? user.name.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .take(2).join()
        : '?';

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: CustomScrollView(slivers: [

        // Header profil
        SliverToBoxAdapter(
          child: Container(
            padding: EdgeInsets.fromLTRB(20, top + 24, 20, 28),
            child: Column(children: [

              // Avatar + nom
              Row(children: [
                // Avatar avec initiales
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: AppRadius.xlAll,
                  ),
                  child: Center(child: Text(initials,
                      style: AppTypography.headingLarge.copyWith(
                          color: Colors.black))),
                ).animate().scale(
                    begin: const Offset(0.8, 0.8),
                    duration: 350.ms, curve: Curves.easeOutBack),

                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? 'Utilisateur',
                        style: AppTypography.headingSmall.copyWith(
                            color: cs.onSurface)),
                    const SizedBox(height: 4),
                    Text(user?.email ?? '',
                        style: AppTypography.bodySmall.copyWith(
                            color: cs.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    if (user?.role != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.12),
                          borderRadius: AppRadius.pill,
                        ),
                        child: Text(
                          user!.role == 'SELLER' ? '🏪 Vendeur' : '🛍️ Acheteur',
                          style: AppTypography.labelSmall.copyWith(
                              color: AppColors.secondary),
                        ),
                      ),
                  ],
                )),
              ]).animate().fadeIn(duration: 400.ms).slideX(begin: -0.04),

            ]),
          ),
        ),

        // Sections menu
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList(delegate: SliverChildListDelegate([

            // Compte
            _MenuSection(title: 'Mon compte', cs: cs, items: [
              _MenuItem(
                icon: Icons.person_outline_rounded,
                label: 'Informations personnelles',
                onTap: () {},
                cs: cs,
              ),
              _MenuItem(
                icon: Icons.location_on_outlined,
                label: 'Mes adresses',
                onTap: () {},
                cs: cs,
              ),
              _MenuItem(
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                onTap: () {},
                cs: cs,
              ),
            ]),
            const SizedBox(height: 16),

            // Apparence
            _MenuSection(title: 'Apparence', cs: cs, items: [
              _MenuItemToggle(
                icon: isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                label: 'Mode sombre',
                value: isDark,
                cs: cs,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  ref.read(themeModeProvider.notifier).state =
                  v ? ThemeMode.dark : ThemeMode.light;
                },
              ),
            ]),
            const SizedBox(height: 16),

            // Aide
            _MenuSection(title: 'Aide & Légal', cs: cs, items: [
              _MenuItem(
                icon: Icons.help_outline_rounded,
                label: 'Centre d\'aide',
                onTap: () {},
                cs: cs,
              ),
              _MenuItem(
                icon: Icons.privacy_tip_outlined,
                label: 'Politique de confidentialité',
                onTap: () {},
                cs: cs,
              ),
              _MenuItem(
                icon: Icons.description_outlined,
                label: 'Conditions d\'utilisation',
                onTap: () {},
                cs: cs,
              ),
            ]),
            const SizedBox(height: 16),

            // Déconnexion
            GestureDetector(
              onTap: () => _confirmLogout(context, ref),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius: AppRadius.smAll,
                  border: Border.all(
                      color: AppColors.error.withOpacity(0.2), width: 1),
                ),
                child: Row(children: [
                  Icon(Icons.logout_rounded, size: 20,
                      color: AppColors.error),
                  const SizedBox(width: 14),
                  Text('Se déconnecter',
                      style: AppTypography.labelLarge.copyWith(
                          color: AppColors.error)),
                ]),
              ),
            ).animate(delay: 100.ms).fadeIn(duration: 300.ms),

            const SizedBox(height: 40),

            // Version
            Center(child: Text('Ma Kplé nou • v1.0.0',
                style: AppTypography.caption.copyWith(
                    color: cs.onSurfaceVariant.withOpacity(0.5)))),
            const SizedBox(height: 32),
          ])),
        ),
      ]),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 24),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Center(child: Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
                color: cs.onSurfaceVariant.withOpacity(0.35),
                borderRadius: AppRadius.pill),
          )),
          const SizedBox(height: 24),
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.logout_rounded,
                size: 24, color: AppColors.error),
          ),
          const SizedBox(height: 16),
          Text('Se déconnecter ?',
              style: AppTypography.headingSmall.copyWith(
                  color: cs.onSurface)),
          const SizedBox(height: 8),
          Text('Vous devrez vous reconnecter pour accéder\nà votre compte.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurfaceVariant)),
          const SizedBox(height: 28),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Center(child: Text('Annuler',
                    style: AppTypography.button.copyWith(
                        color: cs.onSurface))),
              ),
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () {
                Navigator.pop(context);
                ref.read(authProvider.notifier).logout();
              },
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Center(child: Text('Déconnecter',
                    style: AppTypography.button.copyWith(
                        color: Colors.white))),
              ),
            )),
          ]),
        ]),
      ),
    );
  }
}

// Widgets helper
class _MenuSection extends StatelessWidget {
  final String title;
  final List<Widget> items;
  final ColorScheme cs;
  const _MenuSection({
    required this.title, required this.items, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(title, style: AppTypography.labelSmall.copyWith(
            color: cs.onSurfaceVariant,
            letterSpacing: 0.08)),
      ),
      Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: AppRadius.smAll,
          border: Border.all(color: cs.outline, width: 1),
        ),
        child: Column(children: [
          for (int i = 0; i < items.length; i++) ...[
            items[i],
            if (i < items.length - 1)
              Divider(color: cs.outline, height: 1,
                  indent: 50, endIndent: 0),
          ],
        ]),
      ),
    ]).animate().fadeIn(duration: 350.ms).slideY(begin: 0.03, end: 0);
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final ColorScheme cs;
  const _MenuItem({
    required this.icon, required this.label,
    required this.onTap, required this.cs});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, size: 20, color: cs.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(child: Text(label,
              style: AppTypography.bodyMedium.copyWith(
                  color: cs.onSurface))),
          Icon(Icons.chevron_right_rounded, size: 18,
              color: cs.onSurfaceVariant.withOpacity(0.5)),
        ]),
      ),
    );
  }
}

class _MenuItemToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final ColorScheme cs;
  const _MenuItemToggle({
    required this.icon, required this.label,
    required this.value, required this.onChanged, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Icon(icon, size: 20, color: cs.onSurfaceVariant),
        const SizedBox(width: 14),
        Expanded(child: Text(label,
            style: AppTypography.bodyMedium.copyWith(color: cs.onSurface))),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.primary,
          activeTrackColor: AppColors.primary.withOpacity(0.3),
          inactiveThumbColor: cs.onSurfaceVariant,
          inactiveTrackColor: cs.surfaceContainerHigh,
        ),
      ]),
    );
  }
}