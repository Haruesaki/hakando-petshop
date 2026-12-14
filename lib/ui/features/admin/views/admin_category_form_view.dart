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
import '../view_models/admin_categories_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A07 - Tambah / Ubah Kategori Admin Hakando.
class AdminCategoryFormView extends StatefulWidget {
  const AdminCategoryFormView({
    super.key,
    this.initialCategory,
    this.viewModel,
    this.imagePicker,
  });

  final AdminCategory? initialCategory;
  final AdminCategoriesViewModel? viewModel;
  final ImagePicker? imagePicker;

  @override
  State<AdminCategoryFormView> createState() => _AdminCategoryFormViewState();
}

class _AdminCategoryFormViewState extends State<AdminCategoryFormView> {
  late final AdminCategoriesViewModel _viewModel;
  late final bool _ownsViewModel;

  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late bool _isActive;
  String? _selectedPhotoName;
  String? _selectedImagePath;
  Uint8List? _selectedImageBytes;
  bool _isSaving = false;

  bool get _isEditMode => widget.initialCategory != null;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? AdminCategoriesViewModel();

    final cat = widget.initialCategory;
    _nameController = TextEditingController(text: cat?.name ?? '');
    _descController = TextEditingController(text: cat?.description ?? '');
    _isActive = cat?.isActive ?? true;
    _selectedPhotoName = cat?.imageName;
  }

  @override
  void dispose() {
    _nameController.dispose();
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
          : 'kategori_${DateTime.now().millisecondsSinceEpoch}.jpg';
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImagePath = picked.path;
        _selectedPhotoName = fileName;
      });
      showAdminSnackBar(context, 'Foto kategori siap diunggah.');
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
    if (name.isEmpty) {
      showAdminSnackBar(context, 'Nama kategori wajib diisi.');
      return;
    }

    setState(() => _isSaving = true);
    final ok = await _viewModel.saveCategory(
      id: widget.initialCategory?.id,
      name: name,
      slug: widget.initialCategory?.slug,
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
            ? 'Kategori "$name" berhasil diperbarui.'
            : 'Kategori "$name" berhasil ditambahkan.',
      );
      Navigator.of(context).pop(true);
    } else {
      showAdminSnackBar(
        context,
        _viewModel.lastError ?? 'Gagal menyimpan kategori.',
      );
    }
  }

  Widget _buildPhotoPickerCard() {
    final existingUrl = widget.initialCategory?.imageUrl?.trim();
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
        fallbackAsset: 'assets/icons/ic_cat_makanan.svg',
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
                            ? 'Foto Kategori Tersimpan'
                            : 'Unggah Foto (Opsional)'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasSelection
                        ? 'Foto terpilih • Ketuk untuk mengganti'
                        : 'Foto kategori JPG/PNG/WebP, maks. 2 MB',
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
                  title: _isEditMode ? 'Ubah Kategori' : 'Tambah Kategori',
                ),
                const SizedBox(height: 18),
                _buildPhotoPickerCard(),
                const SizedBox(height: 16),
                Text('Nama Kategori *', style: AppTypography.label),
                const SizedBox(height: 7),
                Container(
                  height: AppSpacing.inputHeight,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.inputBorder,
                      width: 1.2,
                    ),
                  ),
                  child: TextField(
                    controller: _nameController,
                    style: AppTypography.bodyMd,
                    cursorColor: AppColors.primaryCta,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: 'Makanan Kucing',
                      hintStyle: AppTypography.bodyMd.copyWith(
                        color: AppColors.mutedText,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Deskripsi Kategori', style: AppTypography.label),
                const SizedBox(height: 7),
                Container(
                  constraints: const BoxConstraints(minHeight: 108),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.inputBorder,
                      width: 1.2,
                    ),
                  ),
                  child: TextField(
                    controller: _descController,
                    maxLines: 4,
                    style: AppTypography.bodyMd,
                    cursorColor: AppColors.primaryCta,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText:
                          'Produk nutrisi harian, camilan, dan suplemen khusus kucing.',
                      hintStyle: AppTypography.bodyMd.copyWith(
                        color: AppColors.mutedText,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AdminSwitchCard(
                  title: 'Status Kategori Aktif',
                  subtitle: 'Tampilkan kategori di halaman Beranda',
                  value: _isActive,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
                const SizedBox(height: 14),
                const AdminInfoBanner(
                  message:
                      'Slug URL dibuat otomatis oleh server saat kategori disimpan.',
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
              label: _isEditMode ? 'Simpan Perubahan' : 'Simpan Kategori',
              isLoading: _isSaving,
              onPressed: _isSaving ? null : _handleSave,
            ),
          ),
        ),
      ),
    );
  }
}