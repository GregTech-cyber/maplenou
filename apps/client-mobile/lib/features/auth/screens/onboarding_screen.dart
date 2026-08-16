import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import 'splash_screen.dart' show kOnboardingSeenKey;

// ── Données des slides ────────────────────────────────────────────────
class _OnboardSlide {
  final String     title;
  final String     subtitle;
  final IconData   icon;
  final Color      accent;
  const _OnboardSlide({
    required this.title, required this.subtitle,
    required this.icon,  required this.accent,
  });
}

const _slides = [
  _OnboardSlide(
    title:    'Des milliers de produits\nau bout des doigts',
    subtitle: 'Parcourez des boutiques locales et trouvez\ntout ce dont vous avez besoin.',
    icon:     Icons.storefront_rounded,
    accent:   AppColors.primary,
  ),
  _OnboardSlide(
    title:    'Payez en toute\nsécurité',
    subtitle: 'T-Money, Flooz ou carte bancaire —\nchoisissez ce qui vous convient.',
    icon:     Icons.payments_rounded,
    accent:   AppColors.secondary,
  ),
  _OnboardSlide(
    title:    'Vendez depuis\nvotre téléphone',
    subtitle: 'Créez votre boutique en quelques minutes\net commencez à vendre dès aujourd\'hui.',
    icon:     Icons.rocket_launch_rounded,
    accent:   AppColors.accent,
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl  = PageController();
  int   _page  = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kOnboardingSeenKey, true);
    if (mounted) context.go('/login');
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final top    = MediaQuery.paddingOf(context).top;
    final slide  = _slides[_page];

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Stack(children: [

        // Pages
        PageView.builder(
          controller: _ctrl,
          itemCount:  _slides.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => _SlidePage(slide: _slides[i]),
        ),

        // Bouton Skip (haut droite)
        Positioned(
          top: top + 16, right: 20,
          child: TextButton(
            onPressed: _finish,
            child: Text('Ignorer',
                style: AppTypography.labelMedium.copyWith(
                    color: cs.onSurfaceVariant)),
          ),
        ),

        // Bas : indicateurs + bouton
        Positioned(
          bottom: bottom + 32, left: 24, right: 24,
          child: Column(mainAxisSize: MainAxisSize.min, children: [

            // Indicateurs de page
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: AppDuration.normal,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width:  active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? slide.accent
                        : cs.onSurfaceVariant.withOpacity(0.25),
                    borderRadius: AppRadius.pill,
                  ),
                );
              }),
            ),

            const SizedBox(height: 32),

            // Bouton principal
            GestureDetector(
              onTap: _next,
              child: AnimatedContainer(
                duration: AppDuration.normal,
                height: 56,
                decoration: BoxDecoration(
                  color:        slide.accent,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Center(child: Text(
                  _page < _slides.length - 1
                      ? 'Suivant'
                      : 'Commencer',
                  style: AppTypography.button.copyWith(
                      color: Colors.black),
                )),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ── Slide individuelle ───────────────────────────────────────────────
class _SlidePage extends StatelessWidget {
  final _OnboardSlide slide;
  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context) {
    final cs  = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.fromLTRB(32, top + 80, 32, 160),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          // Illustration
          Container(
            width: 160, height: 160,
            decoration: BoxDecoration(
              gradient: RadialGradient(colors: [
                slide.accent.withOpacity(0.2),
                slide.accent.withOpacity(0.04),
              ]),
              shape: BoxShape.circle,
            ),
            child: Center(child: Container(
              width: 96, height: 96,
              decoration: BoxDecoration(
                color:        slide.accent.withOpacity(0.15),
                borderRadius: AppRadius.xlAll,
              ),
              child: Icon(slide.icon, size: 48, color: slide.accent),
            )),
          )
              .animate().scale(begin: const Offset(0.7, 0.7),
              duration: 500.ms, curve: Curves.easeOutBack)
              .fadeIn(duration: 300.ms),

          const SizedBox(height: 48),

          Text(slide.title,
              textAlign: TextAlign.center,
              style: AppTypography.displaySmall.copyWith(
                  color: cs.onSurface, height: 1.2))
              .animate(delay: 100.ms).fadeIn(duration: 400.ms)
              .slideY(begin: 0.1, end: 0),

          const SizedBox(height: 16),

          Text(slide.subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                  color: cs.onSurfaceVariant, height: 1.6))
              .animate(delay: 200.ms).fadeIn(duration: 400.ms)
              .slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }
}