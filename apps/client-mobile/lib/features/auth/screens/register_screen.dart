import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../models/auth_models.dart';
import '../providers/auth_provider.dart';

final _roleProvider = StateProvider.autoDispose<String>((_) => 'BUYER');

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl    = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passwordCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    bool valid = true;
    setState(() {
      _nameError     = null;
      _emailError    = null;
      _passwordError = null;

      if (_nameCtrl.text.trim().length < 2) {
        _nameError = 'Le nom doit contenir au moins 2 caractères';
        valid = false;
      }
      if (!RegExp(r'^[\w-.]+@[\w-]+\.\w+$').hasMatch(_emailCtrl.text.trim())) {
        _emailError = 'Format d\'adresse e-mail invalide';
        valid = false;
      }
      if (_passwordCtrl.text.length < 8) {
        _passwordError = 'Le mot de passe doit contenir au moins 8 caractères';
        valid = false;
      }
    });
    return valid;
  }

  Future<void> _submit() async {
    if (!_validate()) return;

    await ref.read(authProvider.notifier).register(
      RegisterRequest(
        name:     _nameCtrl.text.trim(),
        email:    _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        phone:    _phoneCtrl.text.trim(),
        role:     ref.read(_roleProvider),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role      = ref.watch(_roleProvider);
    final isLoading = ref.watch(authProvider) is AuthLoading;
    final bottom    = MediaQuery.paddingOf(context).bottom;
    final top       = MediaQuery.paddingOf(context).top;

    ref.listen<AuthState>(authProvider, (_, next) {
      if (next is AuthError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:         Text(next.message),
            backgroundColor: Colors.red.shade700,
            behavior:        SnackBarBehavior.floating,
          ),
        );
      }
      // AuthSuccess → GoRouter redirige automatiquement via authChangeNotifier
    });

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(children: [
        Positioned(top: -60, left: -80,
            child: Container(width: 240, height: 240,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      AppColors.secondary.withOpacity(0.08), Colors.transparent])))),

        SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              SizedBox(height: top > 0 ? 16 : 24),

              GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.darkSurfaceElevated,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: AppColors.darkBorder),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 16, color: AppColors.darkTextSecondary),
                ),
              ).animate().fadeIn(duration: 300.ms),

              const SizedBox(height: 28),

              Text('Créer un\ncompte',
                  style: AppTypography.displaySmall.copyWith(
                      color: AppColors.darkTextPrimary, height: 1.2))
                  .animate(delay: 60.ms).fadeIn(duration: 400.ms).slideY(begin: 0.15, end: 0),

              const SizedBox(height: 8),
              Text('Rejoignez la communauté Maplenou.',
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.darkTextSecondary))
                  .animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 32),

              _RoleSelector(
                selected: role,
                onChanged: (r) => ref.read(_roleProvider.notifier).state = r,
              ).animate(delay: 140.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 28),

              MknTextField(
                label: 'Nom complet', hint: 'Jean Dupont',
                controller: _nameCtrl, errorText: _nameError,
                prefixIcon: Icon(Icons.person_outline_rounded, size: 18,
                    color: AppColors.darkTextTertiary),
                onChanged: (_) => setState(() => _nameError = null),
              ).animate(delay: 160.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 18),

              MknTextField(
                label: 'Adresse e-mail', hint: 'votre@email.com',
                controller: _emailCtrl, keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                prefixIcon: Icon(Icons.mail_outline_rounded, size: 18,
                    color: AppColors.darkTextTertiary),
                onChanged: (_) => setState(() => _emailError = null),
              ).animate(delay: 190.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 18),

              MknTextField(
                label: 'Téléphone', hint: '+228 90 00 00 00',
                controller: _phoneCtrl, keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                prefixIcon: Icon(Icons.phone_outlined, size: 18,
                    color: AppColors.darkTextTertiary),
              ).animate(delay: 210.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 18),

              MknTextField(
                label: 'Mot de passe', hint: '8 caractères minimum',
                controller: _passwordCtrl, isPassword: true,
                textInputAction: TextInputAction.done,
                errorText: _passwordError,
                prefixIcon: Icon(Icons.lock_outline_rounded, size: 18,
                    color: AppColors.darkTextTertiary),
                onChanged:   (_) => setState(() => _passwordError = null),
                onSubmitted: (_) => isLoading ? null : _submit(),
              ).animate(delay: 230.ms).fadeIn(duration: 350.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 32),

              MknButton(
                label:     "S'inscrire",
                onTap:     isLoading ? null : _submit,
                isLoading: isLoading,
              ).animate(delay: 260.ms).fadeIn(duration: 350.ms),

              const SizedBox(height: 24),

              Center(
                child: RichText(
                  text: TextSpan(
                    style: AppTypography.bodySmall.copyWith(color: AppColors.darkTextSecondary),
                    children: [
                      const TextSpan(text: 'Vous avez déjà un compte ? '),
                      TextSpan(
                        text: 'Se connecter',
                        style: AppTypography.bodySmall.copyWith(
                            color: AppColors.primary, fontWeight: FontWeight.w600),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => context.go(AppRoutes.login),
                      ),
                    ],
                  ),
                ).animate(delay: 300.ms).fadeIn(duration: 350.ms),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ── Sélecteur BUYER / SELLER ─────────────────────────────────────────
class _RoleSelector extends StatelessWidget {
  final String   selected;
  final void Function(String) onChanged;
  const _RoleSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.darkSurfaceElevated,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Row(children: [
        _RoleTab(label: '🛍️  Acheteur',  value: 'BUYER',  selected: selected, onTap: onChanged),
        _RoleTab(label: '🏪  Vendeur',    value: 'SELLER', selected: selected, onTap: onChanged),
      ]),
    );
  }
}

class _RoleTab extends StatelessWidget {
  final String   label, value, selected;
  final void Function(String) onTap;
  const _RoleTab({required this.label, required this.value,
    required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: AppRadius.xsAll,
          ),
          child: Center(
            child: Text(label,
                style: AppTypography.labelMedium.copyWith(
                    color: active ? Colors.black : AppColors.darkTextSecondary)),
          ),
        ),
      ),
    );
  }
}