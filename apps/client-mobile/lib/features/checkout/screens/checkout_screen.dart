import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../../cart/providers/cart_provider.dart';
import '../../orders/models/order_models.dart';
import '../../orders/providers/order_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with WidgetsBindingObserver {

  final _addressCtrl = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _noteCtrl    = TextEditingController();

  PaymentMethod _method  = PaymentMethod.tmoney;
  bool          _isLoading = false;
  bool          _isPolling = false; // état de polling post-paiement
  String?       _currentOrderId;   // sauvegarde l'orderId pour le polling
  String?       _addressError;

  @override
  void initState() {
    super.initState();
    // Observer les changements de cycle de vie (retour depuis navigateur)
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Détection du retour depuis le navigateur FedaPay ─────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed &&
        _currentOrderId != null &&
        !_isPolling) {
      _startPolling(_currentOrderId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs        = Theme.of(context).colorScheme;
    final top       = MediaQuery.paddingOf(context).top;
    final bottom    = MediaQuery.paddingOf(context).bottom;
    final cartState = ref.watch(cartProvider);

    final total = cartState is CartLoaded ? cartState.cart.total : 0.0;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [

        // AppBar
        Container(
          padding: EdgeInsets.fromLTRB(4, top + 8, 20, 8),
          color: cs.surfaceContainerLowest,
          child: Row(children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18,
                  color: cs.onSurface),
              onPressed: _isLoading || _isPolling
                  ? null
                  : () => Navigator.of(context).pop(),
            ),
            Expanded(child: Text(
              _isPolling ? 'Vérification du paiement…' : 'Finaliser la commande',
              style: AppTypography.headingSmall.copyWith(color: cs.onSurface),
            )),
          ]),
        ),
        Divider(color: cs.outline, height: 1),

        // Overlay polling
        if (_isPolling) _PollingOverlay(),

        // Formulaire
        if (!_isPolling)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Adresse
                  _SectionTitle(label: 'Adresse de livraison', cs: cs),
                  const SizedBox(height: 12),
                  MknTextField(
                    label:          'Adresse complète',
                    hint:           'Ex: Tokoin, rue des Conscrits, Lomé',
                    controller:     _addressCtrl,
                    errorText:      _addressError,
                    prefixIcon:     Icon(Icons.location_on_outlined,
                        size: 18, color: cs.onSurfaceVariant),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_addressError != null) {
                        setState(() => _addressError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 32),

                  // Mode de paiement
                  _SectionTitle(label: 'Mode de paiement', cs: cs),
                  const SizedBox(height: 12),
                  ...PaymentMethod.values.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PaymentMethodTile(
                      method:   m,
                      selected: _method == m,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _method = m);
                      },
                      cs: cs,
                    ),
                  )),

                  // Numéro téléphone (Mobile Money uniquement)
                  if (_method == PaymentMethod.tmoney ||
                      _method == PaymentMethod.flooz) ...[
                    const SizedBox(height: 4),
                    MknTextField(
                      label:          'Numéro ${_method.label}',
                      hint:           '+228 9X XX XX XX',
                      controller:     _phoneCtrl,
                      keyboardType:   TextInputType.phone,
                      prefixIcon:     Text(_method.icon,
                          style: const TextStyle(fontSize: 16)),
                      textInputAction: TextInputAction.next,
                    ).animate().fadeIn(duration: 250.ms).slideY(begin: -0.05),
                    const SizedBox(height: 24),
                  ] else
                    const SizedBox(height: 24),

                  // Note
                  _SectionTitle(label: 'Note (optionnel)', cs: cs),
                  const SizedBox(height: 12),
                  MknTextField(
                    label:          'Instructions pour la livraison',
                    hint:           'Ex: Appeler avant de venir',
                    controller:     _noteCtrl,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 32),

                  // Récapitulatif
                  _SectionTitle(label: 'Récapitulatif', cs: cs),
                  const SizedBox(height: 12),
                  if (cartState is CartLoaded) ...[
                    ...cartState.cart.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color:        cs.surfaceContainerHigh,
                            borderRadius: AppRadius.smAll,
                          ),
                          child: Center(child: Text('×${item.quantity}',
                              style: AppTypography.labelSmall.copyWith(
                                  color: cs.onSurface))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(item.productName,
                            style: AppTypography.bodySmall.copyWith(
                                color: cs.onSurface),
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text('${item.subtotal.toStringAsFixed(0)} F',
                            style: AppTypography.priceSmall.copyWith(
                                color: cs.onSurface)),
                      ]),
                    )),
                    Divider(color: cs.outline, height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total à payer',
                            style: AppTypography.labelLarge.copyWith(
                                color: cs.onSurface)),
                        Text('${total.toStringAsFixed(0)} FCFA',
                            style: AppTypography.priceLarge.copyWith(
                                color: AppColors.primary)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
      ]),

      // Bouton sticky
      bottomNavigationBar: _isPolling
          ? const SizedBox.shrink()
          : Container(
        padding: EdgeInsets.fromLTRB(
            20, 14, 20, MediaQuery.paddingOf(context).bottom + 16),
        decoration: BoxDecoration(
          color:  cs.surfaceContainerLowest,
          border: Border(top: BorderSide(color: cs.outline, width: 1)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurfaceVariant)),
              Text('${total.toStringAsFixed(0)} FCFA',
                  style: AppTypography.priceMedium.copyWith(
                      color: cs.onSurface)),
            ],
          ),
          const SizedBox(height: 12),
          MknButton(
            label:     'Confirmer et payer',
            isLoading: _isLoading,
            onTap:     _submit,
            icon: Icon(Icons.lock_outline_rounded,
                size: 16, color: Colors.black),
          ),
        ]),
      ),
    );
  }

  // Soumission
  Future<void> _submit() async {
    final address = _addressCtrl.text.trim();
    if (address.isEmpty) {
      setState(() => _addressError = 'L\'adresse est obligatoire');
      return;
    }

    setState(() => _isLoading = true);

    final req = PlaceOrderRequest(
      addressCity: address,
      paymentMethod:   _method,
      phoneNumber:     _phoneCtrl.text.trim().isEmpty
          ? null : _phoneCtrl.text.trim(),
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );

    try {
      final paymentResponse =
      await ref.read(ordersProvider.notifier).placeOrder(req);

      // Sauvegarder l'orderId pour le polling
      _currentOrderId = paymentResponse.orderId;

      // Ouvrir la page FedaPay dans le navigateur externe
      if (_method != PaymentMethod.stripe &&
          paymentResponse.redirectUrlOrClientSecret.isNotEmpty) {
        final uri = Uri.parse(paymentResponse.redirectUrlOrClientSecret);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          // launchUrl retourne dès que le navigateur est ouvert.
          // Le polling démarre quand l'utilisateur revient dans l'app
          // via didChangeAppLifecycleState (AppLifecycleState.resumed).
        }
      }
      // Pour Stripe (carte), on peut lancer directement le polling
      if (_method == PaymentMethod.stripe) {
        _startPolling(_currentOrderId!);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur lors de la commande. Veuillez réessayer.',
              style: AppTypography.bodySmall),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Polling du statut de commande
  Future<void> _startPolling(String orderId) async {
    if (_isPolling) return;
    setState(() => _isPolling = true);

    const maxAttempts = 15;
    const interval    = Duration(seconds: 2);

    for (int i = 0; i < maxAttempts; i++) {
      await Future.delayed(interval);
      if (!mounted) return;

      try {
        // Appel direct à l'API pour éviter de dépendre de l'état du provider
        final res = await ref.read(dioClientProvider).dio
            .get('/api/orders/my/$orderId');
        final status = res.data['data']['status'] as String;

        if (status.toUpperCase() == 'CONFIRMED') {
          // Paiement confirmé par le webhook
          if (!mounted) return;
          setState(() => _isPolling = false);
          await ref.read(cartProvider.notifier).clear(); // ← vider le panier ICI
          _currentOrderId = null;
          _showSuccess();
          return;
        }

        if (status.toUpperCase() == 'CANCELLED') {
          // Annulé
          if (!mounted) return;
          setState(() => _isPolling = false);
          _currentOrderId = null;
          _showPaymentFailed();
          return;
        }
        // PENDING → on continue de poller
      } catch (_) {
        // Erreur réseau → on réessaie au prochain cycle
      }
    }

    // Timeout — on laisse l'utilisateur vérifier dans ses commandes
    if (mounted) {
      setState(() => _isPolling = false);
      _currentOrderId = null;
      _showTimeout();
    }
  }

  // Modals résultat
  void _showSuccess() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context:      context,
      isDismissible:false,
      enableDrag:   false,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(
        icon:    Icons.check_rounded,
        iconBg:  AppColors.success.withOpacity(0.12),
        iconColor: AppColors.success,
        title:   'Paiement confirmé !',
        message: 'Votre commande a bien été reçue et confirmée.\nVous serez notifié de son avancement.',
        buttonLabel: 'Voir mes commandes',
        onTap: () {
          Navigator.of(context).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showPaymentFailed() {
    showModalBottomSheet(
      context:         context,
      isDismissible:   true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(
        icon:      Icons.close_rounded,
        iconBg:    AppColors.error.withOpacity(0.12),
        iconColor: AppColors.error,
        title:     'Paiement annulé',
        message:   'Le paiement n\'a pas abouti. Vous pouvez réessayer.',
        buttonLabel: 'Réessayer',
        onTap: () => Navigator.of(context).pop(),
      ),
    );
  }

  void _showTimeout() {
    showModalBottomSheet(
      context:         context,
      isDismissible:   true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultSheet(
        icon:      Icons.hourglass_empty_rounded,
        iconBg:    AppColors.warning.withOpacity(0.12),
        iconColor: AppColors.warning,
        title:     'Vérification en cours',
        message:   'Le paiement est en attente de confirmation.\nConsultez vos commandes dans quelques instants.',
        buttonLabel: 'Voir mes commandes',
        onTap: () {
          Navigator.of(context).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _PollingOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56, height: 56,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color:       AppColors.primary,
                ),
              ),
              const SizedBox(height: 28),
              Text('Vérification du paiement',
                  style: AppTypography.headingSmall.copyWith(
                      color: cs.onSurface)),
              const SizedBox(height: 10),
              Text(
                'Votre paiement est en cours de traitement.\nNe quittez pas l\'application.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                    color: cs.onSurfaceVariant),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms),
        ),
      ),
    );
  }
}

class _ResultSheet extends StatelessWidget {
  final IconData icon;
  final Color    iconBg;
  final Color    iconColor;
  final String   title;
  final String   message;
  final String   buttonLabel;
  final VoidCallback onTap;

  const _ResultSheet({
    required this.icon, required this.iconBg, required this.iconColor,
    required this.title, required this.message,
    required this.buttonLabel, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs     = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(24, 32, 24, bottom + 32),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, size: 36, color: iconColor),
        ).animate().scale(begin: const Offset(0, 0), end: const Offset(1, 1),
            duration: 400.ms, curve: Curves.elasticOut),
        const SizedBox(height: 20),
        Text(title,
            style: AppTypography.headingMedium.copyWith(color: cs.onSurface)),
        const SizedBox(height: 8),
        Text(message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
                color: cs.onSurfaceVariant)),
        const SizedBox(height: 28),
        MknButton(label: buttonLabel, onTap: onTap),
      ]),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String      label;
  final ColorScheme cs;
  const _SectionTitle({required this.label, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 3, height: 16,
          decoration: BoxDecoration(
              color: AppColors.primary, borderRadius: AppRadius.pill)),
      const SizedBox(width: 8),
      Text(label, style: AppTypography.labelLarge.copyWith(
          color: cs.onSurface)),
    ]);
  }
}

class _PaymentMethodTile extends StatelessWidget {
  final PaymentMethod method;
  final bool          selected;
  final VoidCallback  onTap;
  final ColorScheme   cs;
  const _PaymentMethodTile({
    required this.method, required this.selected,
    required this.onTap,  required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.08)
              : cs.surfaceContainer,
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: selected ? AppColors.primary : cs.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          Text(method.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(method.label,
                  style: AppTypography.labelLarge.copyWith(
                      color: cs.onSurface)),
              if (method.label != null)
                Text(method.label!,
                    style: AppTypography.caption.copyWith(
                        color: cs.onSurfaceVariant)),
            ],
          )),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 20, height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.primary : cs.outlineVariant,
                width: selected ? 5 : 2,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}