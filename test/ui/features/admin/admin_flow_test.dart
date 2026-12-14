import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hakando/app/app_routes.dart';
import 'package:hakando/data/models/auth_response.dart';
import 'package:hakando/data/repositories/admin_repository.dart';
import 'package:hakando/data/repositories/auth_repository.dart';
import 'package:hakando/data/repositories/profile_repository.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/auth_session_bus.dart';
import 'package:hakando/data/services/catalog_api_service.dart';
import 'package:hakando/data/services/history_api_service.dart';
import 'package:hakando/data/services/notification_api_service.dart';
import 'package:hakando/data/services/profile_api_service.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/startup_session_result.dart';
import 'package:hakando/domain/models/user_profile.dart';
import 'package:hakando/ui/core/theme/app_theme.dart';
import 'package:hakando/ui/core/widgets/hakando_network_image.dart';
import 'package:hakando/ui/features/admin/view_models/admin_categories_view_model.dart';
import 'package:hakando/ui/features/admin/view_models/admin_dashboard_view_model.dart';
import 'package:hakando/ui/features/admin/view_models/admin_inbox_view_model.dart';
import 'package:hakando/ui/features/admin/view_models/admin_products_view_model.dart';
import 'package:hakando/ui/features/admin/view_models/admin_profile_view_model.dart';
import 'package:hakando/ui/features/admin/views/admin_categories_view.dart';
import 'package:hakando/ui/features/admin/views/admin_category_form_view.dart';
import 'package:hakando/ui/features/admin/views/admin_home_view.dart';
import 'package:hakando/ui/features/admin/views/admin_notifications_view.dart';
import 'package:hakando/ui/features/admin/views/admin_product_form_view.dart';
import 'package:hakando/ui/features/admin/views/admin_products_view.dart';
import 'package:hakando/ui/features/admin/views/admin_profile_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

class _FakeImagePicker extends ImagePicker {
  _FakeImagePicker(this.nextFile);

  XFile? nextFile;
  int pickCalls = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    pickCalls++;
    return nextFile;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    return const AuthResponse(token: 'fake-token');
  }

  @override
  Future<StartupSessionResult> verifyStartupSession({
    List<PetItem> existingPets = const [],
  }) async {
    return const StartupSessionResult(status: StartupSessionStatus.unauthenticated);
  }

  @override
  Future<void> logout() async {}
}

class _SpyProfileRepository extends ProfileRepository {
  _SpyProfileRepository({
    required super.profileApiService,
    required super.tokenStorage,
    this.failFetchProfile = false,
  });

  bool failFetchProfile;
  int updateProfileCalls = 0;
  String? lastName;
  String? lastPhone;
  String? lastAddress;
  String? lastCity;
  String? lastProvince;
  int uploadAvatarCalls = 0;
  int deleteAvatarCalls = 0;

  @override
  Future<UserProfile> fetchProfile({required List<PetItem> existingPets}) async {
    if (failFetchProfile) {
      throw const ApiException('Tidak dapat terhubung ke server.');
    }
    return super.fetchProfile(existingPets: existingPets);
  }

  @override
  Future<UserProfile> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? fullName,
    String? gender,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    List<PetItem> existingPets = const [],
  }) {
    updateProfileCalls++;
    lastName = name;
    lastPhone = phone;
    lastAddress = address;
    lastCity = city;
    lastProvince = province;
    return super.updateProfile(
      name: name,
      email: email,
      phone: phone,
      fullName: fullName,
      gender: gender,
      birthDate: birthDate,
      address: address,
      city: city,
      province: province,
      postalCode: postalCode,
      existingPets: existingPets,
    );
  }

  @override
  Future<String?> uploadAvatar({
    String? filePath,
    List<int>? fileBytes,
    String? filename,
  }) {
    uploadAvatarCalls++;
    return super.uploadAvatar(
      filePath: filePath,
      fileBytes: fileBytes,
      filename: filename,
    );
  }

  @override
  Future<void> deleteAvatar() {
    deleteAvatarCalls++;
    return super.deleteAvatar();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const baseUrl = 'https://mola.forloop.my.id/api';
  const apiKey = 'test-api-key';

  late AuthSessionBus sessionBus;
  late TokenStorageService tokenStorage;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'hakando_auth_token': '14|admin-token',
    });
    tokenStorage = TokenStorageService();
    sessionBus = AuthSessionBus(
      nowProvider: () => DateTime.utc(2026, 12, 13, 18, 30, 0),
    );
  });

  tearDown(() async {
    await sessionBus.dispose();
  });

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  ApiClient buildApiClient(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    return ApiClient(
      httpClient: MockClient(handler),
      tokenStorage: tokenStorage,
      sessionBus: sessionBus,
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
  }

  AdminRepository buildAdminRepo(
    Future<http.Response> Function(http.Request request) handler, {
    String storeCategoryPrefix = 'hewan',
  }) {
    final apiClient = buildApiClient(handler);
    return AdminRepository(
      catalogApiService: CatalogApiService(apiClient: apiClient),
      notificationApiService: NotificationApiService(apiClient: apiClient),
      historyApiService: HistoryApiService(apiClient: apiClient),
      enableRemoteApi: true,
      storeCategoryPrefix: storeCategoryPrefix,
    );
  }

  Widget wrapScreen(
    Widget child, {
    RouteFactory? onGenerateRoute,
  }) {
    return MaterialApp(
      theme: AppTheme.light,
      home: child,
      onGenerateRoute: onGenerateRoute,
    );
  }

  group('Admin UI Flow Integration', () {
    testWidgets(
      'AdminHomeView memanggil syncFromApi saat initState dan memperbarui stok cepat',
      (WidgetTester tester) async {
        configureViewport(tester);
        final recorded = <String>[];
        final repo = buildAdminRepo((request) async {
          recorded.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path == '/api/categories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'name': 'Makanan Hewan (Kucing)',
                    'slug': 'makanan-hewan-kucing',
                    'description': 'Nutrisi harian',
                    'is_active': true,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/products/category/1') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 20,
                    'category': {'id': 1, 'name': 'Makanan Kucing'},
                    'name': 'Pasir Wangi 5L',
                    'slug': 'pasir-wangi-5l',
                    'sku': 'PW-005',
                    'price': 45000,
                    'stock': 2,
                    'weight': 5.0,
                    'is_active': true,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/notifications') {
            return http.Response(
              jsonEncode({'success': true, 'data': []}),
              200,
            );
          }
          if (request.method == 'GET' && request.url.path == '/api/histories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 91,
                    'activity': 'Sinkronisasi',
                    'description': 'Stok toko diperiksa',
                    'created_at': DateTime.now().toIso8601String(),
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'PUT' && request.url.path == '/api/products/20') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 20,
                  'category': {'id': 1, 'name': 'Makanan Kucing'},
                  'name': 'Pasir Wangi 5L',
                  'slug': 'pasir-wangi-5l',
                  'sku': 'PW-005',
                  'price': 45000,
                  'stock': body['stock'],
                  'weight': 5.0,
                  'is_active': true,
                },
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        });

        final vm = AdminDashboardViewModel(repository: repo);
        addTearDown(vm.dispose);

        await tester.pumpWidget(wrapScreen(AdminHomeView(viewModel: vm)));
        await tester.pumpAndSettle();

        expect(recorded, contains('GET /api/categories'));
        expect(recorded, contains('GET /api/products/category/1'));
        expect(recorded, contains('GET /api/histories'));
        expect(find.text('Pasir Wangi 5L'), findsOneWidget);
        expect(find.text('Sinkronisasi • Stok toko diperiksa'), findsOneWidget);

        await tester.tap(find.text('Atur'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '15');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(recorded, contains('PUT /api/products/20'));
        expect(repo.getProductById('20')?.stock, 15);
      },
    );

    testWidgets(
      'AdminCategoriesView dan AdminCategoryFormView menambah kategori dengan ImagePicker serta menampilkan error API saat gagal hapus',
      (WidgetTester tester) async {
        configureViewport(tester);
        final recorded = <String>[];
        var rejectDelete = false;
        String? capturedMultipartHeader;

        final repo = buildAdminRepo((request) async {
          recorded.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path == '/api/categories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'name': 'Makanan Hewan (Kucing)',
                    'slug': 'makanan-hewan-kucing',
                    'description': 'Nutrisi harian',
                    'image_url':
                        'https://mola.forloop.my.id/storage/categories/cat.png',
                    'is_active': true,
                    'products_count': 0,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/products/category/1') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/notifications') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' && request.url.path == '/api/histories') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'POST' && request.url.path == '/api/categories') {
            capturedMultipartHeader = request.headers['Content-Type'];
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 12,
                  'name': 'Vitamin Anabul',
                  'slug': 'vitamin-anabul',
                  'description': '',
                  'is_active': true,
                  'products_count': 0,
                },
              }),
              201,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/categories/1') {
            if (rejectDelete) {
              return http.Response(
                jsonEncode({
                  'message': 'Kategori masih dipakai transaksi aktif.',
                }),
                409,
              );
            }
            return http.Response(jsonEncode({'success': true}), 200);
          }
          return http.Response('Not found', 404);
        });

        final vm = AdminCategoriesViewModel(repository: repo);
        addTearDown(vm.dispose);

        final fakePicker = _FakeImagePicker(
          XFile.fromData(
            Uint8List.fromList([1, 2, 3, 4]),
            path: 'vitamin.png',
            name: 'vitamin.png',
          ),
        );

        await tester.pumpWidget(
          wrapScreen(
            AdminCategoriesView(viewModel: vm),
            onGenerateRoute: (settings) {
              if (settings.name == AppRoutes.adminCategoryForm) {
                return MaterialPageRoute<void>(
                  builder: (_) => AdminCategoryFormView(
                    viewModel: vm,
                    imagePicker: fakePicker,
                  ),
                );
              }
              return null;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Makanan Hewan (Kucing)'), findsOneWidget);
        expect(find.byType(HakandoNetworkImage), findsOneWidget);

        // Uji kegagalan hapus menampilkan pesan error API pada SnackBar.
        rejectDelete = true;
        await tester.tap(find.bySemanticsLabel('Hapus Makanan Hewan (Kucing)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(
          find.text('Kategori masih dipakai transaksi aktif.'),
          findsOneWidget,
        );

        // Buka form tambah kategori via '+ Tambah'.
        await tester.tap(find.text('+ Tambah'));
        await tester.pumpAndSettle();

        expect(find.text('Tambah Kategori'), findsOneWidget);

        // Pilih foto via mock ImagePicker.
        await tester.tap(find.text('Unggah Foto (Opsional)'));
        await tester.pumpAndSettle();
        expect(fakePicker.pickCalls, 1);
        expect(find.text('vitamin.png'), findsOneWidget);

        // Isi nama kategori saja (deskripsi kosong dikirim apa adanya).
        await tester.enterText(
          find.widgetWithText(TextField, 'Makanan Kucing'),
          'Vitamin Anabul',
        );
        await tester.tap(find.text('Simpan Kategori'));
        await tester.pumpAndSettle();

        expect(recorded, contains('POST /api/categories'));
        expect(capturedMultipartHeader, contains('multipart/form-data'));
        expect(find.text('Vitamin Anabul'), findsOneWidget);
        expect(repo.getCategoryById('12')?.description, '');
      },
    );

    testWidgets(
      'AdminProductsView dan AdminProductFormView memvalidasi SKU wajib dan menyimpan produk baru',
      (WidgetTester tester) async {
        configureViewport(tester);
        final recorded = <String>[];
        Map<String, dynamic>? capturedProductJson;

        final repo = buildAdminRepo((request) async {
          recorded.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path == '/api/categories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 3,
                    'name': 'Aksesoris Hewan',
                    'slug': 'aksesoris-hewan',
                    'is_active': true,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/products/category/3') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 70,
                    'category': {'id': 3, 'name': 'Aksesoris'},
                    'name': 'Kalung Lonceng',
                    'slug': 'kalung-lonceng',
                    'sku': 'KL-070',
                    'price': 28000,
                    'stock': 8,
                    'weight': 0.1,
                    'image_url':
                        'https://mola.forloop.my.id/storage/products/kalung.jpg',
                    'is_active': true,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/notifications') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' && request.url.path == '/api/histories') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'POST' && request.url.path == '/api/products') {
            capturedProductJson =
                jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 71,
                  'category': {'id': 3, 'name': 'Aksesoris'},
                  'name': 'Harness Kucing S',
                  'slug': 'harness-kucing-s',
                  'sku': 'HRN-001',
                  'price': 65000,
                  'stock': 12,
                  'weight': 0.25,
                  'is_active': true,
                },
              }),
              201,
            );
          }
          return http.Response('Not found', 404);
        });

        final vm = AdminProductsViewModel(repository: repo);
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          wrapScreen(
            AdminProductsView(viewModel: vm),
            onGenerateRoute: (settings) {
              if (settings.name == AppRoutes.adminProductForm) {
                return MaterialPageRoute<void>(
                  builder: (_) => AdminProductFormView(viewModel: vm),
                );
              }
              return null;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kalung Lonceng'), findsOneWidget);
        expect(find.byType(HakandoNetworkImage), findsOneWidget);

        await tester.tap(find.text('+ Tambah'));
        await tester.pumpAndSettle();

        expect(find.text('Tambah Produk'), findsOneWidget);
        expect(find.text('SKU *'), findsOneWidget);

        // Isi nama, harga, stok tanpa SKU -> wajib tertahan validasi SKU.
        await tester.enterText(
          find.widgetWithText(TextField, 'Royal Canin Hair & Skin 2kg'),
          'Harness Kucing S',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '245000'),
          '65000',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '25'),
          '12',
        );

        await tester.tap(find.text('Simpan Produk'));
        await tester.pumpAndSettle();

        expect(find.text('SKU produk wajib diisi.'), findsOneWidget);
        expect(find.text('Tambah Produk'), findsOneWidget);
        expect(recorded.contains('POST /api/products'), isFalse);

        // Lengkapi SKU lalu simpan produk.
        await tester.enterText(
          find.widgetWithText(TextField, 'HK-FD-001'),
          'HRN-001',
        );
        await tester.tap(find.text('Simpan Produk'));
        await tester.pumpAndSettle();

        expect(recorded, contains('GET /api/products/category/3'));
        expect(recorded, contains('POST /api/products'));
        expect(capturedProductJson?['sku'], 'HRN-001');
        expect(capturedProductJson?['category_id'], 3);
        expect(find.text('Harness Kucing S'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminProductFormView memilih kategori HDK secara default saat daftar berisi kategori lain dan HDK',
      (WidgetTester tester) async {
        configureViewport(tester);
        Map<String, dynamic>? capturedProductJson;

        final repo = buildAdminRepo(
          (request) async {
            if (request.method == 'GET' &&
                request.url.path == '/api/categories') {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': [
                    {
                      'id': 10,
                      'name': 'Makanan Umum',
                      'slug': 'makanan-umum',
                      'is_active': true,
                    },
                    {
                      'id': 20,
                      'name': 'HDK',
                      'slug': 'hdk',
                      'is_active': true,
                    },
                  ],
                }),
                200,
              );
            }
            if (request.method == 'GET' &&
                request.url.path.startsWith('/api/products/category/')) {
              return http.Response(jsonEncode({'success': true, 'data': []}), 200);
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/notifications') {
              return http.Response(jsonEncode({'success': true, 'data': []}), 200);
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/histories') {
              return http.Response(jsonEncode({'success': true, 'data': []}), 200);
            }
            if (request.method == 'POST' && request.url.path == '/api/products') {
              capturedProductJson =
                  jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': {
                    'id': 88,
                    'category': {'id': 20, 'name': 'HDK'},
                    'name': 'Snack HDK',
                    'slug': 'snack-hdk',
                    'sku': 'HDK-088',
                    'price': 35000,
                    'stock': 10,
                    'weight': 0.5,
                    'is_active': true,
                  },
                }),
                201,
              );
            }
            return http.Response('Not found', 404);
          },
          storeCategoryPrefix: '',
        );

        await repo.syncFromApi();
        final vm = AdminProductsViewModel(repository: repo);
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          wrapScreen(AdminProductFormView(viewModel: vm)),
        );
        await tester.pumpAndSettle();

        expect(find.text('HDK'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextField, 'Royal Canin Hair & Skin 2kg'),
          'Snack HDK',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'HK-FD-001'),
          'HDK-088',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '245000'),
          '35000',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '25'),
          '10',
        );

        await tester.tap(find.text('Simpan Produk'));
        await tester.pumpAndSettle();

        expect(capturedProductJson, isNotNull);
        expect(capturedProductJson?['category_id'], 20);
      },
    );

    testWidgets(
      'AdminNotificationsView mendukung Baca Semua dan hapus notifikasi via API',
      (WidgetTester tester) async {
        configureViewport(tester);
        final recorded = <String>[];

        final repo = buildAdminRepo((request) async {
          recorded.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path == '/api/categories') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' && request.url.path == '/api/products') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' && request.url.path == '/api/histories') {
            return http.Response(jsonEncode({'success': true, 'data': []}), 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/notifications') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 501,
                    'title': 'Stok Kritis',
                    'message': 'Snack kucing tersisa 1 pak',
                    'type': 'stock',
                    'is_read': false,
                  },
                  {
                    'id': 502,
                    'title': 'Pesanan Baru',
                    'message': 'Order #102 menunggu pengemasan',
                    'type': 'order',
                    'is_read': false,
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'PUT' &&
              request.url.path == '/api/notifications/read-all') {
            return http.Response(
              jsonEncode({'success': true, 'unread_count': 0}),
              200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/notifications/501') {
            return http.Response(jsonEncode({'success': true}), 200);
          }
          return http.Response('Not found', 404);
        });

        final vm = AdminInboxViewModel(repository: repo);
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          wrapScreen(AdminNotificationsView(viewModel: vm)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum Dibaca (2)'), findsOneWidget);
        expect(find.text('Stok Kritis'), findsOneWidget);

        await tester.tap(find.text('Baca Semua'));
        await tester.pumpAndSettle();

        expect(recorded, contains('PUT /api/notifications/read-all'));
        expect(find.text('Belum Dibaca (0)'), findsOneWidget);

        await tester.tap(find.byTooltip('Hapus notifikasi').first);
        await tester.pumpAndSettle();

        expect(recorded, contains('DELETE /api/notifications/501'));
        expect(find.text('Stok Kritis'), findsNothing);
        expect(find.text('Pesanan Baru'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminProfileView menandai offline jika fetch gagal dan cache kosong',
      (WidgetTester tester) async {
        configureViewport(tester);

        final offlineAdminRepo = buildAdminRepo((request) async {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        });
        final offlineProfileRepo = _SpyProfileRepository(
          profileApiService: ProfileApiService(
            apiClient: buildApiClient((_) async => http.Response('{}', 500)),
          ),
          tokenStorage: tokenStorage,
          failFetchProfile: true,
        );
        final offlineVm = AdminProfileViewModel(
          adminRepository: offlineAdminRepo,
          authRepository: _FakeAuthRepository(),
          profileRepository: offlineProfileRepo,
        );
        addTearDown(offlineVm.dispose);

        await tester.pumpWidget(wrapScreen(AdminProfileView(viewModel: offlineVm)));
        await tester.pumpAndSettle();

        expect(offlineVm.isVerifiedOnline, isFalse);
        expect(find.text('Mode Offline'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminProfileView dialog Edit Profil & Foto memanggil ProfileRepository.updateProfile serta menampilkan Riwayat dari GET /histories',
      (WidgetTester tester) async {
        configureViewport(tester);

        final onlineAdminRepo = buildAdminRepo((request) async {
          if (request.url.path == '/api/histories') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 301,
                    'activity': 'Update stok',
                    'description': 'Whiskas Tuna 1.2kg',
                    'created_at': DateTime.now().toIso8601String(),
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        });

        final onlineProfileRepo = _SpyProfileRepository(
          profileApiService: ProfileApiService(
            apiClient: buildApiClient((request) async {
              if (request.method == 'GET' && request.url.path == '/api/profile') {
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'user': {
                        'name': 'Admin Toko Awal',
                        'email': 'admin@hakando.id',
                        'role': 'admin',
                      },
                      'profile': {
                        'full_name': 'Admin Toko Awal',
                        'phone': '0812000111',
                        'address': 'Jl. Kartini No. 1',
                        'city': 'Bandar Lampung',
                        'province': 'Lampung',
                        'avatar_url':
                            'https://mola.forloop.my.id/storage/avatars/admin.jpg',
                      },
                    },
                  }),
                  200,
                );
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/profile/avatar') {
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'avatar_url':
                          'https://mola.forloop.my.id/storage/avatars/admin-baru.jpg',
                    },
                  }),
                  200,
                );
              }
              if (request.method == 'PUT' && request.url.path == '/api/profile') {
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'user': {
                        'name': body['name'],
                        'email': 'admin@hakando.id',
                        'role': 'admin',
                      },
                      'profile': {
                        'full_name': body['full_name'] ?? body['name'],
                        'phone': body['phone'],
                        'address': body['address'],
                        'city': body['city'],
                        'province': body['province'],
                        'avatar_url':
                            'https://mola.forloop.my.id/storage/avatars/admin-baru.jpg',
                      },
                    },
                  }),
                  200,
                );
              }
              if (request.method == 'DELETE' &&
                  request.url.path == '/api/profile/avatar') {
                return http.Response(jsonEncode({'success': true}), 200);
              }
              return http.Response('Not found', 404);
            }),
          ),
          tokenStorage: tokenStorage,
        );

        final onlineVm = AdminProfileViewModel(
          adminRepository: onlineAdminRepo,
          authRepository: _FakeAuthRepository(),
          profileRepository: onlineProfileRepo,
        );
        addTearDown(onlineVm.dispose);

        final fakePicker = _FakeImagePicker(
          XFile.fromData(
            Uint8List.fromList([5, 6, 7, 8]),
            path: 'avatar_admin.jpg',
            name: 'avatar_admin.jpg',
          ),
        );

        await tester.pumpWidget(
          wrapScreen(
            AdminProfileView(
              viewModel: onlineVm,
              imagePicker: fakePicker,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(onlineVm.isVerifiedOnline, isTrue);
        expect(find.text('Terverifikasi Online'), findsOneWidget);
        expect(find.text('Admin Toko Awal'), findsOneWidget);
        expect(find.byType(HakandoNetworkImage), findsOneWidget);

        // Buka dialog Edit Profil & Foto.
        await tester.tap(find.text('Edit Profil & Foto'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih Foto'));
        await tester.pumpAndSettle();
        expect(onlineProfileRepo.uploadAvatarCalls, 1);

        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Admin *'),
          'Admin Hakando Pro',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Nomor Telepon'),
          '081399988877',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(onlineProfileRepo.updateProfileCalls, 1);
        expect(onlineProfileRepo.lastName, 'Admin Hakando Pro');
        expect(onlineProfileRepo.lastPhone, '081399988877');
        expect(onlineVm.profile.role, 'admin');
        expect(onlineVm.profile.membershipLabel, 'Admin Toko');
        expect(find.text('Admin Hakando Pro'), findsOneWidget);

        // Uji hapus foto avatar melalui dialog.
        await tester.tap(find.text('Edit Profil & Foto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus Foto'));
        await tester.pumpAndSettle();
        expect(onlineProfileRepo.deleteAvatarCalls, 1);
        expect(onlineVm.profile.avatarUrl, isNull);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // Buka sheet Riwayat Aktivitas Admin yang ter-hydrate dari GET /histories.
        await tester.tap(find.text('Riwayat Aktivitas Admin'));
        await tester.pumpAndSettle();
        expect(find.text('Update stok • Whiskas Tuna 1.2kg'), findsOneWidget);
      },
    );

    test(
      'AdminProfileViewModel fallback ke GET /profile saat POST avatar tanpa avatar_url dan menjaga avatarUrl saat PUT /profile',
      () async {
        var profileFetchCount = 0;
        var avatarUploaded = false;
        final profileRepo = ProfileRepository(
          profileApiService: ProfileApiService(
            apiClient: buildApiClient((request) async {
              if (request.method == 'GET' && request.url.path == '/api/profile') {
                profileFetchCount++;
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'user': {
                        'name': 'Admin Toko',
                        'email': 'admin@hakando.id',
                        'role': 'admin',
                      },
                      'profile': {
                        'full_name': 'Admin Toko',
                        'avatar_url': avatarUploaded
                            ? 'https://mola.forloop.my.id/storage/avatars/admin-fallback.jpg'
                            : null,
                      },
                    },
                  }),
                  200,
                );
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/profile/avatar') {
                avatarUploaded = true;
                return http.Response(
                  jsonEncode({'success': true, 'message': 'Avatar diunggah'}),
                  200,
                );
              }
              if (request.method == 'PUT' && request.url.path == '/api/profile') {
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                return http.Response(
                  jsonEncode({
                    'success': true,
                    'data': {
                      'user': {
                        'name': body['name'],
                        'email': 'admin@hakando.id',
                        'role': 'admin',
                      },
                      'profile': {
                        'full_name': body['full_name'] ?? body['name'],
                      },
                    },
                  }),
                  200,
                );
              }
              return http.Response('Not found', 404);
            }),
          ),
          tokenStorage: tokenStorage,
        );

        final adminRepo = buildAdminRepo(
          (request) async => http.Response(jsonEncode({'data': []}), 200),
        );
        final vm = AdminProfileViewModel(
          adminRepository: adminRepo,
          authRepository: _FakeAuthRepository(),
          profileRepository: profileRepo,
        );
        addTearDown(vm.dispose);

        await vm.refreshData();
        expect(vm.profile.avatarUrl, isNull);

        final uploadErr = await vm.uploadAvatarBytes(
          const [1, 2, 3, 4],
          filename: 'avatar.jpg',
        );
        expect(uploadErr, isNull);
        expect(profileFetchCount, greaterThanOrEqualTo(2));
        expect(
          vm.profile.avatarUrl,
          'https://mola.forloop.my.id/storage/avatars/admin-fallback.jpg',
        );

        final updateErr = await vm.updateAdminProfile(name: 'Admin Baru');
        expect(updateErr, isNull);
        expect(vm.profile.name, 'Admin Baru');
        expect(
          vm.profile.avatarUrl,
          'https://mola.forloop.my.id/storage/avatars/admin-fallback.jpg',
        );
      },
    );
  });
}
