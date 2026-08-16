import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../models/auth_models.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ── Validation locale ──────────────────────────────────────────────
  bool _validate() {
    bool valid = true;
    setState(() {
      _emailError = null;
      _passwordError = null;

      if (_emailCtrl.text.trim().isEmpty) {
        _emailError = 'L\'adresse e-mail est requise';
        valid = false;
      } else if (!RegExp(r'^[\w-.]+@[\w-]+\.\w+$').hasMatch(_emailCtrl.text.trim())) {
        _emailError = 'Format d\'adresse e-mail invalide';
        valid = false;
      }

      if (_passwordCtrl.text.isEmpty) {
        _passwordError = 'Le mot de passe est requis';
        valid = false;
      }
    });
    return valid;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    ref.read(authProvider.notifier).login(
      LoginRequest(
        email:    _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState is AuthLoading;
    final bottom    = MediaQuery.paddingOf(context).bottom;
    final top       = MediaQuery.paddingOf(context).top;

    // Écoute les changements d'état — affiche l'erreur sans naviguer
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is AuthError) {
        setState(() => _passwordError = next.message);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [

          // ── Arrière-plan décoratif ──────────────────────────────
          Positioned(
            top: -80, right: -100,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0, left: -80,
            child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.secondary.withOpacity(0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── Contenu scrollable ─────────────────────────────────
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  SizedBox(height: top + 16),

                  // Logo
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
                      .scale(
                    begin: const Offset(0.7, 0.7),
                    duration: 500.ms,
                    curve: Curves.easeOutBack,
                  )
                      .fadeIn(),

                  const SizedBox(height: 32),

                  // Titre
                  Text(
                    'Bienvenue\nsur Maplenou',
                    style: AppTypography.displaySmall.copyWith(
                      color:  AppColors.darkTextPrimary,
                      height: 1.2,
                    ),
                  )
                      .animate(delay: 100.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.15, end: 0),

                  const SizedBox(height: 8),

                  Text(
                    'Connectez-vous pour accéder à votre compte.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.darkTextSecondary,
                    ),
                  )
                      .animate(delay: 150.ms)
                      .fadeIn(duration: 400.ms),

                  const SizedBox(height: 40),

                  // ── Formulaire ─────────────────────────────────
                  MknTextField(
                    label:           'Adresse e-mail',
                    hint:            'votre@email.com',
                    controller:      _emailCtrl,
                    keyboardType:    TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    errorText:       _emailError,
                    autofocus:       false,
                    prefixIcon:      Icon(
                      Icons.mail_outline_rounded,
                      size:  18,
                      color: AppColors.darkTextTertiary,
                    ),
                    onChanged: (_) => setState(() => _emailError = null),
                  )
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 20),

                  MknTextField(
                    label:           'Mot de passe',
                    hint:            '••••••••',
                    controller:      _passwordCtrl,
                    isPassword:      true,
                    textInputAction: TextInputAction.done,
                    errorText:       _passwordError,
                    prefixIcon:      Icon(
                      Icons.lock_outline_rounded,
                      size:  18,
                      color: AppColors.darkTextTertiary,
                    ),
                    onChanged:   (_) => setState(() => _passwordError = null),
                    onSubmitted: (_) => _submit(),
                  )
                      .animate(delay: 250.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 12),

                  // Mot de passe oublié
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {/* TODO */},
                      style: TextButton.styleFrom(
                        padding:     EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Mot de passe oublié ?',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                      .animate(delay: 300.ms)
                      .fadeIn(duration: 400.ms),

                  const SizedBox(height: 32),

                  // Bouton de connexion
                  MknButton(
                    label:     'Se connecter',
                    isLoading: isLoading,
                    onTap:     isLoading ? null : _submit,
                  )
                      .animate(delay: 350.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 28),

                  // Séparateur
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.darkBorder)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'ou',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.darkTextTertiary,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.darkBorder)),
                    ],
                  )
                      .animate(delay: 400.ms)
                      .fadeIn(duration: 400.ms),

                  const SizedBox(height: 28),

                  // Bouton inscription
                  MknButton(
                    label:    'Créer un compte',
                    outlined: true,
                    onTap:    () => context.go(AppRoutes.register),
                  )
                      .animate(delay: 450.ms)
                      .fadeIn(duration: 400.ms),

                  const SizedBox(height: 32),

                  // CGU
                  Center(
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: AppTypography.caption.copyWith(
                          color: AppColors.darkTextTertiary,
                        ),
                        children: [
                          const TextSpan(text: 'En continuant, vous acceptez nos '),
                          TextSpan(
                            text: 'Conditions d\'utilisation',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.primary,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {/* TODO */},
                          ),
                          const TextSpan(text: ' et notre '),
                          TextSpan(
                            text: 'Politique de confidentialité',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.primary,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {/* TODO */},
                          ),
                        ],
                      ),
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: 400.ms),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}