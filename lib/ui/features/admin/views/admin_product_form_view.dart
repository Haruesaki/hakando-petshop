import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_network_image.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../../../core/widgets/hakando_tap_scale.dart';
import '../view_models/admin_products_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A06 - Tambah / Ubah Produk Admin Hakando.
class AdminProductFormView extends StatefulWidget {
  const AdminProductFormView({
    super.key,
    this.initialProduct,
    this.viewModel,
    this.imagePicker,
  });

  final AdminProduct? initialProduct;
  final AdminProductsViewModel? viewModel;
  final ImagePicker? imagePicker;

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
  String? _selectedImagePath;
  Uint8List? _selectedImageBytes;
  bool _isSaving = false;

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
    _selectedCategoryId = p?.categoryId ?? _resolveDefaultCategoryId(categories);
    _isActive = p?.isActive ?? true;
    _selectedPhotoName = p?.imageName;
  }

  String _resolveDefaultCategoryId(List<AdminCategory> categories) {
    if (categories.isEmpty) return 'cat-makanan-kucing';
    final hdkCategory = categories.where((c) {
      final slug = c.slug?.trim().toLowerCase();
      return slug == 'hdk' ||
          (slug?.startsWith('hdk-') ?? false) ||
          c.name.trim().toUpperCase() == 'HDK';
    }).firstOrNull;
    return hdkCategory?.id ?? categories.first.id;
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

  Future<void> _pickImage() async {
    if (_isSaving) return;
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final fileName = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'produk_${DateTime.now().millisecondsSinceEpoch}.jpg';
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImagePath = picked.path;
        _selectedPhotoName = fileName;
      });
      showAdminSnackBar(
        context,
        'Foto produk siap diunggah bersama data produk.',
      );
    } catch (_) {
      if (mounted) {
        showAdminSnackBar(
          context,
          'Tidak dapat membuka galeri pada perangkat ini.',
        );
      }
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    final sku = _skuController.text.trim();
    final price = int.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());
    final weightText = _weightController.text.trim().replaceAll(',', '.');
    final weight = weightText.isEmpty ? 1.0 : double.tryParse(weightText);

    if (name.isEmpty) {
      showAdminSnackBar(context, 'Nama produk wajib diisi.');
      return;
    }
    if (sku.isEmpty) {
      showAdminSnackBar(context, 'SKU produk wajib diisi.');
      return;
    }
    if (_selectedCategoryId.trim().isEmpty) {
      showAdminSnackBar(context, 'Pilih kategori produk terlebih dahulu.');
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
    if (weight == null || weight < 0) {
      showAdminSnackBar(context, 'Masukkan berat produk yang valid.');
      return;
    }

    setState(() => _isSaving = true);
    final ok = await _viewModel.saveProduct(
      id: widget.initialProduct?.id,
      name: name,
      categoryId: _selectedCategoryId,
      slug: widget.initialProduct?.slug,
      sku: sku,
      price: price,
      stock: stock,
      weightKg: weight,
      description: _descController.text.trim(),
      isActive: _isActive,
      imageName: _selectedPhotoName,
      imagePath: _selectedImagePath,
      imageBytes: _selectedImageBytes,
      imageFilename: _selectedPhotoName,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      showAdminSnackBar(
        context,
        _isEditMode
            ? 'Perubahan produk "$name" disimpan.'
            : 'Produk "$name" berhasil ditambahkan.',
      );
      Navigator.of(context).pop(true);
    } else {
      showAdminSnackBar(
        context,
        _viewModel.lastError ?? 'Gagal menyimpan produk.',
      );
    }
  }

  Widget _buildPhotoPickerCard() {
    final existingUrl = widget.initialProduct?.imageUrl?.trim();
    final hasExistingUrl = existingUrl != null && existingUrl.isNotEmpty;
    final hasMemoryBytes =
        _selectedImageBytes != null && _selectedImageBytes!.isNotEmpty;

    Widget preview;
    if (hasMemoryBytes) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Image.memory(
          _selectedImageBytes!,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.primaryCta,
            size: 24,
          ),
        ),
      );
    } else if (hasExistingUrl) {
      preview = HakandoNetworkImage(
        imageUrl: existingUrl,
        fallbackAsset: 'assets/icons/ic_product_placeholder.svg',
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        fallbackPadding: const EdgeInsets.all(12),
        fallbackColorFilter: const ColorFilter.mode(
          AppColors.primaryCta,
          BlendMode.srcIn,
        ),
      );
    } else {
      preview = Icon(
        _selectedPhotoName != null
            ? Icons.check_circle_outline_rounded
            : Icons.photo_camera_outlined,
        color: AppColors.primaryCta,
        size: 24,
      );
    }

    final hasSelection = _selectedPhotoName != null || hasExistingUrl;
    return HakandoTapScale(
      pressedScale: 0.98,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      onTap: _pickImage,
      child: AdminSurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.secondaryTint,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: preview,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedPhotoName ??
                        (hasExistingUrl
                            ? 'Foto Produk Tersimpan'
                            : 'Unggah Foto (Opsional)'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasSelection
                        ? 'Foto terpilih • Ketuk untuk mengganti'
                        : 'Format JPG/PNG/WebP, maks. 2 MB',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.canvasOverlayStyle,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final categories = _viewModel.categories;
          if (categories.every((c) => c.id != _selectedCategoryId) &&
              categories.isNotEmpty) {
            _selectedCategoryId = _isEditMode
                ? categories.first.id
                : _resolveDefaultCategoryId(categories);
          }
          final dropdownValue = categories.any((c) => c.id == _selectedCategoryId)
              ? _selectedCategoryId
              : null;

          return Scaffold(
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
                    _buildPhotoPickerCard(),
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
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(
                            color: AppColors.inputBorder,
                            width: 1.2,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: dropdownValue,
                            hint: Text(
                              'Pilih kategori',
                              style: AppTypography.bodyMd.copyWith(
                                color: AppColors.mutedText,
                              ),
                            ),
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
                            label: 'SKU *',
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
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _handleSave,
                ),
              ),
            ),
          );
        },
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