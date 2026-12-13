import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/admin_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/hakando_primary_button.dart';
import '../view_models/admin_categories_view_model.dart';
import '../widgets/admin_common_widgets.dart';

/// Layar A07 - Tambah / Ubah Kategori Admin Hakando.
class AdminCategoryFormView extends StatefulWidget {
  const AdminCategoryFormView({
    super.key,
    this.initialCategory,
    this.viewModel,
  });

  final AdminCategory? initialCategory;
  final AdminCategoriesViewModel? viewModel;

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

  void _handleSave() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showAdminSnackBar(context, 'Nama kategori wajib diisi.');
      return;
    }

    _viewModel.saveCategory(
      id: widget.initialCategory?.id,
      name: name,
      description: _descController.text.trim().isEmpty
          ? 'Koleksi produk $name pilihan.'
          : _descController.text.trim(),
      isActive: _isActive,
      imageName: _selectedPhotoName,
    );

    showAdminSnackBar(
      context,
      _isEditMode
          ? 'Kategori "$name" berhasil diperbarui.'
          : 'Kategori "$name" berhasil ditambahkan.',
    );
    Navigator.of(context).pop();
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
                AdminPhotoUploadCard(
                  subtitle: 'Foto kategori JPG/PNG/WebP, maks. 2 MB',
                  selectedFileName: _selectedPhotoName,
                  onTap: () {
                    setState(() {
                      _selectedPhotoName = 'kategori_hakando.png';
                    });
                    showAdminSnackBar(
                      context,
                      'Foto kategori siap diunggah.',
                    );
                  },
                ),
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
              onPressed: _handleSave,
            ),
          ),
        ),
      ),
    );
  }
}