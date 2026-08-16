import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../providers/auth_provider.dart';

const kOnboardingSeenKey = 'mkn_onboarding_seen';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigationDone  = false;
  bool _animationDone   = false;
  bool _authResolved    = false;

  @override
  void initState() {
    super.initState();

    // Condition 1 : attendre la fin des animations
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      _animationDone = true;
      _tryNavigate();
    });

    // Condition 2 : authProvider peut déjà être résolu si pas de token
    // (AuthInitial sans token stocké = résolu immédiatement)
    // On vérifie après un microtask pour laisser le provider s'initialiser
    Future.microtask(() {
      if (!mounted) return;
      final current = ref.read(authProvider);
      // AuthLoading = token trouvé, vérification en cours → attendre ref.listen
      // AuthInitial = pas de token → déjà résolu
      // AuthSuccess / AuthError → déjà résolu
      if (current is! AuthLoading) {
        _authResolved = true;
        _tryNavigate();
      }
    });
  }

  void _tryNavigate() {
    if (_navigationDone || !_animationDone || !_authResolved) return;
    _navigationDone = true;
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;

    final authState = ref.read(authProvider);

    // Token valide → Home directement
    if (authState is AuthSuccess) {
      context.go('/home');
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    // En mode debug : décommenter pour forcer l'affichage de l'onboarding
    if (kDebugMode) await prefs.remove(kOnboardingSeenKey);

    final seenOnboard = prefs.getBool(kOnboardingSeenKey) ?? false;
    debugPrint('SplashScreen → seenOnboard=$seenOnboard');

    if (mounted) {
      context.go(seenOnboard ? '/login' : '/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is AuthLoading) return;
      if (_authResolved) return;
      _authResolved = true;
      _tryNavigate();
    });

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(children: [

        // Cercles décoratifs
        Positioned(
          top: -120, right: -80,
          child: Container(
            width: 320, height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withOpacity(0.06),
            ),
          ),
        ),
        Positioned(
          bottom: -100, left: -60,
          child: Container(
            width: 260, height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.secondary.withOpacity(0.05),
            ),
          ),
        ),

        // Contenu centré
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/logo-test.png',
                width: 80,
                height: 80,
                fit: BoxFit.cover,
              ),
            )
                .animate()
                .scale(begin: const Offset(0.6, 0.6),
                duration: 600.ms, curve: Curves.easeOutBack)
                .fadeIn(duration: 400.ms),

            const SizedBox(height: 24),

            Text('Maplenou',
                style: AppTypography.displayMedium.copyWith(
                    color: AppColors.darkTextPrimary))
                .animate(delay: 400.ms)
                .fadeIn(duration: 500.ms)
                .slideY(begin: 0.2, end: 0, curve: Curves.easeOut),

            const SizedBox(height: 8),

            Text('Votre marché, partout avec vous',
                style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.darkTextSecondary))
                .animate(delay: 600.ms)
                .fadeIn(duration: 500.ms)
                .slideY(begin: 0.2, end: 0, curve: Curves.easeOut),
          ]),
        ),

        // Indicateur en bas
        Positioned(
          bottom: 60, left: 0, right: 0,
          child: Column(children: [
            SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 12),
            Text('Chargement…',
                style: AppTypography.caption.copyWith(
                    color: AppColors.darkTextTertiary)),
          ]).animate(delay: 900.ms).fadeIn(duration: 400.ms),
        ),
      ]),
    );
  }
}