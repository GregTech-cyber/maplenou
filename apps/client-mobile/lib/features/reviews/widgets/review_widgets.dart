// lib/features/reviews/widgets/review_widgets.dart
//
// Contient tous les widgets avis réutilisables :
//   • ReviewsSection     — bloc complet à intégrer dans ProductDetailScreen
//   • _ReviewSummaryCard — note moyenne + barres de distribution
//   • _ReviewCard        — une carte d'avis individuelle
//   • _StarRow           — rangée d'étoiles (lecture ou saisie)
//   • ReviewFormSheet    — bottom sheet de soumission d'avis
//
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../models/review_models.dart';
import '../providers/review_provider.dart';

class ReviewsSection extends ConsumerWidget {
  final String productId;
  const ReviewsSection({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs             = Theme.of(context).colorScheme;
    final summaryAsync   = ref.watch(reviewSummaryProvider(productId));
    final reviewsState   = ref.watch(reviewsProvider(productId));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      // ── En-tête ────────────────────────────────────────────────
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
        child: Row(children: [
          Expanded(child: Text('Avis clients',
              style: AppTypography.headingSmall.copyWith(
                  color: cs.onSurface))),
          // Bouton écrire un avis
          GestureDetector(
            onTap: () => _showReviewForm(context, productId),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.10),
                borderRadius: AppRadius.pill,
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.edit_outlined, size: 14,
                    color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Donner mon avis',
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary)),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),

      // Résumé note
      summaryAsync.when(
        loading: () => const SizedBox.shrink(),
        error:   (_, __) => const SizedBox.shrink(),
        data: (summary) => summary.total == 0
            ? const SizedBox.shrink()
            : Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ReviewSummaryCard(summary: summary, cs: cs),
        ).animate().fadeIn(duration: 350.ms),
      ),

      // Liste avis
      switch (reviewsState) {
        ReviewsLoading() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.primary)),
        ),

        ReviewsError() => Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text('Aucun avis pour l\'instant.',
              style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurfaceVariant))),
        ),

        ReviewsLoaded(:final reviews) when reviews.isEmpty =>
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Soyez le premier à laisser un avis.',
                  style: AppTypography.bodySmall.copyWith(
                      color: cs.onSurfaceVariant)),
            ),

        ReviewsLoaded(:final reviews, :final hasMore) => Column(
          children: [
            ...reviews.asMap().entries.map((e) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: _ReviewCard(review: e.value, cs: cs)
                  .animate(delay: (e.key * 40).ms)
                  .fadeIn(duration: 280.ms)
                  .slideY(begin: 0.04, end: 0),
            )),
            if (hasMore)
              TextButton(
                onPressed: () =>
                    ref.read(reviewsProvider(productId).notifier)
                        .fetch(),
                child: Text('Voir plus d\'avis',
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary)),
              ),
          ],
        ),

        _ => const SizedBox.shrink(),
      },

      const SizedBox(height: 24),
    ]);
  }

  void _showReviewForm(BuildContext context, String productId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReviewFormSheet(productId: productId),
    );
  }
}

class _ReviewSummaryCard extends StatelessWidget {
  final ReviewSummary summary;
  final ColorScheme   cs;
  const _ReviewSummaryCard({required this.summary, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border:       Border.all(color: cs.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Note globale
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(summary.average.toStringAsFixed(1),
                style: AppTypography.displayLarge.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w700)),
            _StarRow(rating: summary.average.round(), size: 16),
            const SizedBox(height: 4),
            Text('${summary.total} avis',
                style: AppTypography.caption.copyWith(
                    color: cs.onSurfaceVariant)),
          ]),

          const SizedBox(width: 20),
          const VerticalDivider(width: 1),
          const SizedBox(width: 20),

          // Barres de distribution
          Expanded(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (i) {
              final star  = 5 - i;
              final count = summary.distribution[star] ?? 0;
              final pct   = summary.total > 0
                  ? count / summary.total : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  Text('$star',
                      style: AppTypography.caption.copyWith(
                          color: cs.onSurfaceVariant)),
                  const SizedBox(width: 4),
                  Icon(Icons.star_rounded, size: 10,
                      color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(child: ClipRRect(
                    borderRadius: AppRadius.pill,
                    child: LinearProgressIndicator(
                      value:            pct,
                      minHeight:        6,
                      backgroundColor:  cs.surfaceContainerHigh,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary),
                    ),
                  )),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 24,
                    child: Text('$count',
                        textAlign: TextAlign.right,
                        style: AppTypography.caption.copyWith(
                            color: cs.onSurfaceVariant)),
                  ),
                ]),
              );
            }),
          )),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review      review;
  final ColorScheme cs;
  const _ReviewCard({required this.review, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border:       Border.all(color: cs.outline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header : initiales + nom + date
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.secondary.withOpacity(0.6),
                  AppColors.primary.withOpacity(0.5),
                ],
                begin: Alignment.topLeft,
                end:   Alignment.bottomRight,
              ),
              borderRadius: AppRadius.smAll,
            ),
            child: Center(child: Text(
              _initials(review.userName),
              style: AppTypography.labelSmall.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700),
            )),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(review.userName,
                  style: AppTypography.labelMedium.copyWith(
                      color: cs.onSurface)),
              Text(_timeAgo(review.createdAt),
                  style: AppTypography.caption.copyWith(
                      color: cs.onSurfaceVariant)),
            ],
          )),
          _StarRow(rating: review.rating, size: 13),
        ]),

        // Commentaire
        if (review.comment != null && review.comment!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(review.comment!,
              style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurface, height: 1.5)),
        ],
      ]),
    );
  }

  String _initials(String name) {
    return name.trim().split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase())
        .take(2)
        .join();
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays >= 365) return '${(diff.inDays / 365).floor()} an(s)';
    if (diff.inDays >= 30)  return '${(diff.inDays / 30).floor()} mois';
    if (diff.inDays >= 1)   return '${diff.inDays}j';
    if (diff.inHours >= 1)  return '${diff.inHours}h';
    return 'maintenant';
  }
}

class _StarRow extends StatelessWidget {
  final int    rating;   // 1–5
  final double size;
  const _StarRow({required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: List.generate(5, (i) =>
        Icon(
          i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size:  size,
          color: i < rating ? AppColors.primary : Colors.grey.withOpacity(0.4),
        ),
    ));
  }
}

class _InteractiveStars extends StatelessWidget {
  final int      rating;
  final ValueChanged<int> onChanged;
  const _InteractiveStars({required this.rating, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children:
    List.generate(5, (i) {
      final filled = i < rating;
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(i + 1);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size:  40,
            color: filled
                ? AppColors.primary
                : Colors.grey.withOpacity(0.35),
          ).animate(target: filled ? 1 : 0)
              .scaleXY(begin: 1, end: 1.15,
              duration: const Duration(milliseconds: 150)),
        ),
      );
    }),
    );
  }
}

class ReviewFormSheet extends ConsumerStatefulWidget {
  final String productId;
  const ReviewFormSheet({super.key, required this.productId});

  @override
  ConsumerState<ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends ConsumerState<ReviewFormSheet> {
  final _commentCtrl = TextEditingController();
  int  _rating  = 0;
  bool _loading = false;
  String? _ratingError;

  @override
  void dispose() {
    _commentCtrl.dispose();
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
          color:        cs.surfaceContainer,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          // Handle
          const SizedBox(height: 12),
          Center(child: Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
                color: cs.onSurfaceVariant.withOpacity(0.35),
                borderRadius: AppRadius.pill),
          )),
          const SizedBox(height: 20),

          Text('Votre avis',
              style: AppTypography.headingSmall.copyWith(
                  color: cs.onSurface)),
          const SizedBox(height: 6),
          Text('Partagez votre expérience avec ce produit',
              style: AppTypography.bodySmall.copyWith(
                  color: cs.onSurfaceVariant)),
          const SizedBox(height: 24),

          // Étoiles interactives
          _InteractiveStars(
            rating:    _rating,
            onChanged: (v) => setState(() {
              _rating      = v;
              _ratingError = null;
            }),
          ),

          // Label note
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              key: ValueKey(_rating),
              _rating == 0 ? 'Touchez pour noter'
                  : _ratingLabel(_rating),
              style: AppTypography.labelMedium.copyWith(
                color: _rating == 0
                    ? cs.onSurfaceVariant
                    : AppColors.primary,
              ),
            ),
          ),

          if (_ratingError != null) ...[
            const SizedBox(height: 4),
            Text(_ratingError!,
                style: AppTypography.caption.copyWith(
                    color: AppColors.error)),
          ],

          const SizedBox(height: 20),

          // Commentaire
          MknTextField(
            label:          'Commentaire (optionnel)',
            hint:           'Décrivez votre expérience...',
            controller:     _commentCtrl,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 24),

          MknButton(
            label:     'Publier l\'avis',
            isLoading: _loading,
            onTap:     _submit,
            icon: Icon(Icons.send_rounded, size: 16, color: Colors.black),
          ),
        ]),
      ),
    );
  }

  String _ratingLabel(int r) => switch (r) {
    1 => 'Très insatisfait',
    2 => 'Insatisfait',
    3 => 'Correct',
    4 => 'Satisfait',
    5 => 'Excellent !',
    _ => '',
  };

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _ratingError = 'Choisissez une note');
      return;
    }
    setState(() => _loading = true);
    HapticFeedback.lightImpact();
    try {
      await ref.read(reviewsProvider(widget.productId).notifier)
          .submit(ReviewRequest(
        rating:  _rating,
        comment: _commentCtrl.text.trim(),
      ));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur lors de la publication.',
              style: AppTypography.bodySmall),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}