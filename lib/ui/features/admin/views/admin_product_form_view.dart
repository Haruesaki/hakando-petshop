import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../view_models/admin_products_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A06 - Tambah / Ubah Produk Admin Hakando.
class AdminProductFormView extends StatefulWidget {
  const AdminProductFormView({
    super.key,
    this.initialProduct,
    this.viewModel,
  });

  final AdminProduct? initialProduct;
  final AdminProductsViewModel? viewModel;

  @override
  State<AdminProductFormView> createState() => _AdminProductFormViewState();
}

class _AdminProductFormViewState extends State<AdminProductFormView> {
  late final AdminProductsViewModel _viewModel;
  late final bool _ownsViewModel;

  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _weightController;
  late final TextEditingController _descController;

  late String _selectedCategoryId;
  late bool _isActive;
  String? _selectedPhotoName;

  bool get _isEditMode => widget.initialProduct != null;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminProductsViewModel();

    final p = widget.initialProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _priceController =
        TextEditingController(text: p != null ? '${p.price}' : '');
    _stockController =
        TextEditingController(text: p != null ? '${p.stock}' : '');
    _weightController =
        TextEditingController(text: p != null ? '${p.weightKg}' : '');
    _descController = TextEditingController(text: p?.description ?? '');

    final categories = _viewModel.categories;
    _selectedCategoryId = p?.categoryId ??
        (categories.isNotEmpty ? categories.first.id : 'cat-makanan-kucing');
    _isActive = p?.isActive ?? true;
    _selectedPhotoName = p?.imageName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    _descController.dispose();
    if (_ownsViewModel) _viewModel.dispose();
    super.dispose();
  }

  void _handleSave() {
    final name = _nameController.text.trim();
    final price = int.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());
    final weight = double.tryParse(
          _weightController.text.trim().replaceAll(',', '.'),
        ) ??
        1.0;

    if (name.isEmpty) {
      showAdminSnackBar(context, 'Nama produk wajib diisi.');
      return;
    }
    if (price == null || price <= 0) {
      showAdminSnackBar(context, 'Masukkan harga produk yang valid.');
      return;
    }
    if (stock == null || stock < 0) {
      showAdminSnackBar(context, 'Masukkan jumlah stok yang valid.');
      return;
    }

    _viewModel.saveProduct(
      id: widget.initialProduct?.id,
      name: name,
      categoryId: _selectedCategoryId,
      sku: _skuController.text,
      price: price,
      stock: stock,
      weightKg: weight,
      description: _descController.text,
      isActive: _isActive,
      imageName: _selectedPhotoName,
    );

    showAdminSnackBar(
      context,
      _isEditMode
          ? 'Perubahan produk "$name" disimpan.'
          : 'Produk "$name" berhasil ditambahkan.',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _viewModel.categories;
    if (categories.every((c) => c.id != _selectedCategoryId) &&
        categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.screenTop,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminBackHeader(
                  title: _isEditMode ? 'Ubah Produk' : 'Tambah Produk',
                ),
                const SizedBox(height: 18),
                AdminPhotoUploadCard(
                  subtitle: 'Format JPG/PNG/WebP, maks. 2 MB',
                  selectedFileName: _selectedPhotoName,
                  onTap: () {
                    setState(() {
                      _selectedPhotoName = 'produk_hakando.jpg';
                    });
                    showAdminSnackBar(
                      context,
                      'Foto produk siap diunggah bersama data produk.',
                    );
                  },
                ),
                const SizedBox(height: 16),
                _FormFieldBlock(
                  label: 'Nama Produk *',
                  child: _AdminInputBox(
                    controller: _nameController,
                    hintText: 'Royal Canin Hair & Skin 2kg',
                  ),
                ),
                const SizedBox(height: 14),
                _FormFieldBlock(
                  label: 'Kategori *',
                  child: Container(
                    height: AppSpacing.inputHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: AppColors.inputBorder,
                        width: 1.2,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategoryId,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.mutedText,
                        ),
                        style: AppTypography.bodyMd,
                        items: categories
                            .map(
                              (cat) => DropdownMenuItem<String>(
                                value: cat.id,
                                child: Text(cat.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedCategoryId = value);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _FormFieldBlock(
                        label: 'SKU',
                        child: _AdminInputBox(
                          controller: _skuController,
                          hintText: 'HK-FD-001',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FormFieldBlock(
                        label: 'Harga (Rp) *',
                        child: _AdminInputBox(
                          controller: _priceController,
                          hintText: '245000',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _FormFieldBlock(
                        label: 'Stok *',
                        child: _AdminInputBox(
                          controller: _stockController,
                          hintText: '25',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FormFieldBlock(
                        label: 'Berat (kg)',
                        child: _AdminInputBox(
                          controller: _weightController,
                          hintText: '2.0',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _FormFieldBlock(
                  label: 'Deskripsi Produk',
                  child: _AdminInputBox(
                    controller: _descController,
                    hintText:
                        'Formula nutrisi lengkap menjaga bulu sehat & berkilau.',
                    maxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
                AdminSwitchCard(
                  title: 'Status Produk Aktif',
                  subtitle: 'Tampilkan produk di etalase Mall',
                  value: _isActive,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            12,
            AppSpacing.screenHorizontal,
            14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.warmBorder)),
          ),
          child: SafeArea(
            top: false,
            child: HakandoPrimaryButton(
              label: _isEditMode ? 'Simpan Perubahan' : 'Simpan Produk',
              onPressed: _handleSave,
            ),
          ),
        ),
      ),
    );
  }
}

class _FormFieldBlock extends StatelessWidget {
  const _FormFieldBlock({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _AdminInputBox extends StatelessWidget {
  const _AdminInputBox({
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        minHeight: maxLines == 1 ? AppSpacing.inputHeight : 96,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.inputBorder, width: 1.2),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: AppTypography.bodyMd,
        cursorColor: AppColors.primaryCta,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hintText,
          hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.mutedText),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
        ),
      ),
    );
  }
}