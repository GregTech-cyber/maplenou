import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/mkn_widgets.dart';
import '../../catalogue/models/catalogue_models.dart';
import '../../catalogue/providers/catalogue_provider.dart';
import '../models/seller_models.dart';
import '../providers/seller_provider.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  final String   shopId;
  final Product? product;
  const ProductFormScreen({
    super.key,
    required this.shopId,
    this.product,
  });

  bool get isEdit => product != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _nameCtrl     = TextEditingController();
  final _descCtrl     = TextEditingController();
  final _priceCtrl    = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _stockCtrl    = TextEditingController();

  String? _selectedCategoryId;
  XFile?  _pickedImage;

  // États de chargement distincts pour un meilleur feedback
  bool _uploadingImage = false;
  bool _submitting     = false;

  // Erreurs
  String? _nameError, _priceError, _stockError, _categoryError;
  String? _globalError; // erreur générale (upload, réseau…)

  bool get _isLoading => _uploadingImage || _submitting;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      final p = widget.product!;
      _nameCtrl.text      = p.name;
      _descCtrl.text      = p.description ?? '';
      _priceCtrl.text     = p.price.toStringAsFixed(0);
      _discountCtrl.text  = p.discountPrice?.toStringAsFixed(0) ?? '';
      _stockCtrl.text     = p.stockQuantity.toString();
      _selectedCategoryId = p.categoryId;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  // Validation

  bool _validate() {
    bool valid = true;
    setState(() {
      _nameError     = null;
      _priceError    = null;
      _stockError    = null;
      _categoryError = null;
      _globalError   = null;
    });

    final name  = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim());
    final stock = int.tryParse(_stockCtrl.text.trim());

    if (name.isEmpty) {
      _nameError = 'Le nom est obligatoire';
      valid = false;
    }
    if (price == null || price <= 0) {
      _priceError = 'Prix invalide';
      valid = false;
    }
    if (stock == null || stock < 0) {
      _stockError = 'Stock invalide';
      valid = false;
    }
    if (_selectedCategoryId == null) {
      _categoryError = 'Choisissez une catégorie';
      valid = false;
    }
    if (!valid) setState(() {});
    return valid;
  }

  // Sélection image

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(
      source:       ImageSource.gallery,
      maxWidth:     1200,
      imageQuality: 85,
    );
    if (file != null) setState(() => _pickedImage = file);
  }

  // Soumission

  Future<void> _submit() async {
    if (!_validate()) return;
    setState(() => _submitting = true);

    try {
      final req = ProductRequest(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        price: double.parse(_priceCtrl.text.trim()),
        discountPrice: double.tryParse(_discountCtrl.text.trim()),
        stockQuantity: int.parse(_stockCtrl.text.trim()),
        categoryId: _selectedCategoryId!,
      );

      if (widget.isEdit) {
        await ref.read(sellerProductsProvider.notifier)
            .updateProduct(widget.product!.id, req);

        // Si nouvelle image en édition, il faut aussi l'uploader
        if (_pickedImage != null) {
          await ref.read(sellerProductsProvider.notifier)
              .uploadProductImage(widget.product!.id, _pickedImage!);
        }
      } else {
        await ref.read(sellerProductsProvider.notifier)
            .createProduct(widget.shopId, req, _pickedImage);
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _globalError = 'Une erreur est survenue.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // Build

  @override
  Widget build(BuildContext context) {
    final cs         = Theme.of(context).colorScheme;
    final top        = MediaQuery.paddingOf(context).top;
    final bottom     = MediaQuery.paddingOf(context).bottom;
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Column(children: [

        // AppBar
        Container(
          padding: EdgeInsets.fromLTRB(4, top + 8, 20, 8),
          color: cs.surfaceContainerLowest,
          child: Row(children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  size: 18, color: cs.onSurface),
              onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
            ),
            Expanded(child: Text(
              widget.isEdit ? 'Modifier le produit' : 'Nouveau produit',
              style: AppTypography.headingSmall.copyWith(color: cs.onSurface),
            )),
            // Indicateur d'upload discret dans l'AppBar
            if (_uploadingImage)
              Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Text('Upload…',
                    style: AppTypography.caption.copyWith(
                        color: AppColors.primary)),
              ]),
          ]),
        ),
        Divider(color: cs.outline, height: 1),

        // Formulaire
        Expanded(child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 24, 20, bottom + 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Erreur globale
              if (_globalError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:        AppColors.error.withOpacity(0.1),
                    borderRadius: AppRadius.smAll,
                    border: Border.all(
                        color: AppColors.error.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded,
                        size: 16, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_globalError!,
                        style: AppTypography.bodySmall.copyWith(
                            color: AppColors.error))),
                  ]),
                )
                    .animate()
                    .fadeIn(duration: 250.ms)
                    .slideY(begin: -0.1, end: 0),
                const SizedBox(height: 20),
              ],

              // Image
              _SectionLabel(label: 'Photo du produit', cs: cs),
              const SizedBox(height: 12),
              _ImagePicker(
                current: widget.isEdit
                    ? widget.product!.primaryImageUrl : null,
                picked:  _pickedImage,
                onPick:  _isLoading ? () {} : _pickImage,
                cs: cs,
              ),
              const SizedBox(height: 28),

              // Informations
              _SectionLabel(label: 'Informations', cs: cs),
              const SizedBox(height: 12),
              MknTextField(
                label:           'Nom du produit',
                hint:            'Ex: Robe Kente taille M',
                controller:      _nameCtrl,
                errorText:       _nameError,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _nameError = null),
              ),
              const SizedBox(height: 14),
              MknTextField(
                label:           'Description (optionnel)',
                hint:            'Décrivez votre produit',
                controller:      _descCtrl,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 28),

              // Catégorie
              _SectionLabel(label: 'Catégorie', cs: cs),
              const SizedBox(height: 12),
              categories.when(
                loading: () => Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color:        cs.surfaceContainerHigh,
                    borderRadius: AppRadius.smAll,
                  ),
                ),
                error: (_, __) => Text('Erreur chargement catégories',
                    style: AppTypography.bodySmall.copyWith(
                        color: AppColors.error)),
                data: (cats) => _CategoryDropdown(
                  categories: cats,
                  selected:   _selectedCategoryId,
                  errorText:  _categoryError,
                  onChanged: (id) => setState(() {
                    _selectedCategoryId = id;
                    _categoryError      = null;
                  }),
                  cs: cs,
                ),
              ),
              const SizedBox(height: 28),

              // Prix & Stock
              _SectionLabel(label: 'Prix & Stock', cs: cs),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: MknTextField(
                  label:           'Prix (FCFA)',
                  hint:            '0',
                  controller:      _priceCtrl,
                  errorText:       _priceError,
                  keyboardType:    TextInputType.number,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _priceError = null),
                )),
                const SizedBox(width: 12),
                Expanded(child: MknTextField(
                  label:           'Prix promo (optionnel)',
                  hint:            '0',
                  controller:      _discountCtrl,
                  keyboardType:    TextInputType.number,
                  textInputAction: TextInputAction.next,
                )),
              ]),
              const SizedBox(height: 14),
              MknTextField(
                label:           'Stock disponible',
                hint:            '0',
                controller:      _stockCtrl,
                errorText:       _stockError,
                keyboardType:    TextInputType.number,
                prefixIcon:      Icon(Icons.inventory_2_outlined,
                    size: 18, color: cs.onSurfaceVariant),
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() => _stockError = null),
              ),
            ],
          ),
        )),

        // Bouton sticky
        Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 16),
          decoration: BoxDecoration(
            color:  cs.surfaceContainerLowest,
            border: Border(top: BorderSide(color: cs.outline, width: 1)),
          ),
          child: MknButton(
            label: _uploadingImage
                ? 'Upload en cours…'
                : _submitting
                ? 'Enregistrement…'
                : widget.isEdit ? 'Enregistrer' : 'Publier le produit',
            isLoading: _isLoading,
            onTap:     _isLoading ? null : _submit,
            icon: _isLoading ? null : Icon(
              widget.isEdit
                  ? Icons.save_outlined
                  : Icons.publish_rounded,
              size: 16, color: Colors.black,
            ),
          ),
        ),
      ]),
    );
  }
}

// Widgets helper

class _SectionLabel extends StatelessWidget {
  final String label;
  final ColorScheme cs;
  const _SectionLabel({required this.label, required this.cs});

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 3, height: 16,
      decoration: BoxDecoration(
          color: AppColors.primary, borderRadius: AppRadius.pill),
    ),
    const SizedBox(width: 8),
    Text(label, style: AppTypography.labelLarge.copyWith(
        color: cs.onSurface)),
  ]);
}

class _ImagePicker extends StatelessWidget {
  final String?     current;
  final XFile?      picked;
  final VoidCallback onPick;
  final ColorScheme cs;
  const _ImagePicker({
    this.current, this.picked,
    required this.onPick, required this.cs,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onPick,
    child: Container(
      height: 160,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: AppRadius.smAll,
        border: Border.all(
          color: picked != null
              ? AppColors.primary.withOpacity(0.5)
              : cs.outline,
          width: picked != null ? 1.5 : 1,
        ),
      ),
      child: picked != null
          ? ClipRRect(
          borderRadius: AppRadius.smAll,
          child: Image.file(File(picked!.path),
              fit: BoxFit.cover, width: double.infinity))
          : current != null
          ? ClipRRect(
          borderRadius: AppRadius.smAll,
          child: Image.network(current!,
              fit: BoxFit.cover, width: double.infinity))
          : Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 36,
              color: cs.onSurfaceVariant.withOpacity(0.5)),
          const SizedBox(height: 10),
          Text('Ajouter une photo',
              style: AppTypography.labelMedium.copyWith(
                  color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text('Appuyez pour choisir depuis la galerie',
              style: AppTypography.caption.copyWith(
                  color: cs.onSurfaceVariant.withOpacity(0.6))),
        ],
      ),
    ),
  ).animate().fadeIn(duration: 300.ms);
}

class _CategoryDropdown extends StatelessWidget {
  final List<Category> categories;
  final String?        selected;
  final String?        errorText;
  final ValueChanged<String?> onChanged;
  final ColorScheme    cs;
  const _CategoryDropdown({
    required this.categories, this.selected, this.errorText,
    required this.onChanged,  required this.cs,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: errorText != null ? AppColors.error : cs.outline,
            width: errorText != null ? 1.5 : 1,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value:        selected,
            hint:         Text('Choisir une catégorie',
                style: AppTypography.bodyMedium.copyWith(
                    color: cs.onSurfaceVariant)),
            isExpanded:    true,
            dropdownColor: cs.surfaceContainerHigh,
            style: AppTypography.bodyMedium.copyWith(color: cs.onSurface),
            icon: Icon(Icons.keyboard_arrow_down_rounded,
                color: cs.onSurfaceVariant),
            items: categories.map((c) => DropdownMenuItem(
              value: c.id,
              child: Text(c.name,
                  style: AppTypography.bodyMedium.copyWith(
                      color: cs.onSurface)),
            )).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
      if (errorText != null) ...[
        const SizedBox(height: 6),
        Text(errorText!,
            style: AppTypography.caption.copyWith(color: AppColors.error)),
      ],
    ],
  );
}