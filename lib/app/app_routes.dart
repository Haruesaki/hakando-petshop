import 'package:flutter/material.dart';

import '../data/repositories/admin_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../domain/models/admin_models.dart';
import '../domain/models/catalog_models.dart';
import '../domain/models/startup_session_result.dart';
import '../domain/models/transaction_models.dart';
import '../domain/models/user_profile.dart';
import '../ui/features/admin/views/admin_categories_view.dart';
import '../ui/features/admin/views/admin_category_form_view.dart';
import '../ui/features/admin/views/admin_chat_list_view.dart';
import '../ui/features/admin/views/admin_chat_room_view.dart';
import '../ui/features/admin/views/admin_home_view.dart';
import '../ui/features/admin/views/admin_notifications_view.dart';
import '../ui/features/admin/views/admin_order_detail_view.dart';
import '../ui/features/admin/views/admin_orders_view.dart';
import '../ui/features/admin/views/admin_product_form_view.dart';
import '../ui/features/admin/views/admin_products_view.dart';
import '../ui/features/admin/views/admin_profile_view.dart';
import '../ui/features/auth/views/login_view.dart';
import '../ui/features/auth/views/register_view.dart';
import '../ui/features/cart/views/cart_view.dart';
import '../ui/features/cart/views/checkout_view.dart';
import '../ui/features/chat/views/chat_list_view.dart';
import '../ui/features/chat/views/chat_room_view.dart';
import '../ui/features/home/views/home_view.dart';
import '../ui/features/mall/views/category_detail_view.dart';
import '../ui/features/mall/views/mall_view.dart';
import '../ui/features/mall/views/product_detail_view.dart';
import '../ui/features/mall/views/search_view.dart';
import '../ui/features/orders/views/orders_view.dart';
import '../ui/features/profile/views/profile_view.dart';
import '../ui/features/splash/views/splash_view.dart';

/// Argumen rute untuk meneruskan pesan status sesi ke layar Masuk.
class LoginRouteArguments {
  const LoginRouteArguments({
    this.noticeMessage,
    this.fromSplash = false,
    this.transitionDuration,
  });

  final String? noticeMessage;
  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Argumen rute untuk meneruskan hasil verifikasi sesi & cache profil ke Profil.
class ProfileRouteArguments {
  const ProfileRouteArguments({
    this.userEmail,
    this.initialProfile,
    this.isOffline = false,
    this.isVerifiedOnline = false,
    this.statusMessage,
    this.fromSplash = false,
    this.transitionDuration,
  });

  final String? userEmail;
  final UserProfile? initialProfile;
  final bool isOffline;
  final bool isVerifiedOnline;
  final String? statusMessage;
  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Argumen rute untuk membuka layar 14 - Detail Kategori.
class CategoryDetailRouteArguments {
  const CategoryDetailRouteArguments({required this.categoryId});

  final String categoryId;
}

/// Argumen rute untuk membuka layar 08 - Detail Barang.
class ProductDetailRouteArguments {
  const ProductDetailRouteArguments({required this.product});

  final ProductItem product;
}

/// Argumen rute untuk membuka layar 12 - Checkout.
class CheckoutRouteArguments {
  const CheckoutRouteArguments({this.directItems});

  final List<CartItem>? directItems;
}

/// Argumen rute untuk membuka layar 07 - Pesanan.
class OrdersRouteArguments {
  const OrdersRouteArguments({this.initialFilter});

  final OrderStatus? initialFilter;
}

/// Argumen rute untuk membuka layar 11 - Chat Seller.
class ChatRoomRouteArguments {
  const ChatRoomRouteArguments({
    this.threadId = 'thread-seller',
    this.product,
    this.orderId,
  });

  final String threadId;
  final ProductItem? product;
  final String? orderId;
}

/// Argumen rute untuk transisi dari Splash ke 05 - Beranda.
class HomeRouteArguments {
  const HomeRouteArguments({
    this.fromSplash = false,
    this.transitionDuration,
  });

  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Argumen rute untuk transisi dari Splash ke A01 - Beranda Admin.
class AdminHomeRouteArguments {
  const AdminHomeRouteArguments({
    this.fromSplash = false,
    this.transitionDuration,
  });

  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Argumen rute untuk membuka A06 - Form Produk (mode tambah atau ubah).
class AdminProductFormArguments {
  const AdminProductFormArguments({this.product});

  final AdminProduct? product;
}

/// Argumen rute untuk membuka A07 - Form Kategori (mode tambah atau ubah).
class AdminCategoryFormArguments {
  const AdminCategoryFormArguments({this.category});

  final AdminCategory? category;
}

/// Argumen rute untuk membuka A08 - Detail Pesanan Admin.
class AdminOrderDetailArguments {
  const AdminOrderDetailArguments({required this.orderId});

  final String orderId;
}

/// Argumen rute untuk membuka A11 - Balas Chat Pembeli.
class AdminChatRoomArguments {
  const AdminChatRoomArguments({required this.threadId});

  final String threadId;
}

/// Daftar nama route dan generator navigasi aplikasi Hakando.
abstract final class AppRoutes {
  /// Navigator key global untuk navigasi tingkat aplikasi (mis. redirect sesi 401).
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  // --- Rute Pelanggan ---
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String mall = '/mall';
  static const String categoryDetail = '/category-detail';
  static const String search = '/search';
  static const String productDetail = '/product-detail';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orders = '/orders';
  static const String chats = '/chats';
  static const String chatRoom = '/chat-room';
  static const String profile = '/profile';

  // --- Rute Admin Toko (A01 - A11) ---
  static const String adminHome = '/admin';
  static const String adminProducts = '/admin/products';
  static const String adminCategories = '/admin/categories';
  static const String adminOrders = '/admin/orders';
  static const String adminProfile = '/admin/profile';
  static const String adminProductForm = '/admin/product-form';
  static const String adminCategoryForm = '/admin/category-form';
  static const String adminOrderDetail = '/admin/order-detail';
  static const String adminNotifications = '/admin/notifications';
  static const String adminChats = '/admin/chats';
  static const String adminChatRoom = '/admin/chat-room';

  static const Set<String> _adminTabRoutes = {
    adminHome,
    adminProducts,
    adminCategories,
    adminOrders,
    adminProfile,
  };

  /// Memastikan setiap startup aplikasi maupun refresh browser selalu melewati
  /// `SplashView` terlebih dahulu untuk verifikasi token ke backend.
  static List<Route<dynamic>> onGenerateInitialRoutes(
    String initialRouteName,
  ) {
    return [
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: splash),
        builder: (_) => const SplashView(),
      ),
    ];
  }

  static Map<String, WidgetBuilder> get routes => {
        // Pelanggan
        splash: (_) => const SplashView(),
        login: _buildLogin,
        register: (_) => const RegisterView(),
        home: (_) => const HomeView(),
        mall: (_) => const MallView(),
        categoryDetail: _buildCategoryDetail,
        search: (_) => const SearchView(),
        productDetail: _buildProductDetail,
        cart: (_) => const CartView(),
        checkout: _buildCheckout,
        orders: _buildOrders,
        chats: (_) => const ChatListView(),
        chatRoom: _buildChatRoom,
        profile: _buildProfile,

        // Admin Toko
        adminHome: (_) => const AdminHomeView(),
        adminProducts: (_) => const AdminProductsView(),
        adminCategories: (_) => const AdminCategoriesView(),
        adminOrders: (_) => const AdminOrdersView(),
        adminProfile: (_) => const AdminProfileView(),
        adminProductForm: _buildAdminProductForm,
        adminCategoryForm: _buildAdminCategoryForm,
        adminOrderDetail: _buildAdminOrderDetail,
        adminNotifications: (_) => const AdminNotificationsView(),
        adminChats: (_) => const AdminChatListView(),
        adminChatRoom: _buildAdminChatRoom,
      };

  static Widget _buildCheckout(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final directItems = args is CheckoutRouteArguments ? args.directItems : null;
    return CheckoutView(directItems: directItems);
  }

  static Widget _buildOrders(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final filter = args is OrdersRouteArguments
        ? args.initialFilter
        : (args is OrderStatus ? args : null);
    return OrdersView(initialFilter: filter);
  }

  static Widget _buildChatRoom(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ChatRoomRouteArguments) {
      return ChatRoomView(
        threadId: args.threadId,
        initialProduct: args.product,
        orderId: args.orderId,
      );
    }
    return const ChatRoomView();
  }

  static Widget _buildCategoryDetail(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final categoryId = args is CategoryDetailRouteArguments
        ? args.categoryId
        : (args is String ? args : 'kucing');
    return CategoryDetailView(categoryId: categoryId);
  }

  static Widget _buildProductDetail(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final product = args is ProductDetailRouteArguments
        ? args.product
        : (args is ProductItem
            ? args
            : CatalogRepository.shared.getAllProducts().first);
    return ProductDetailView(product: product);
  }

  static Widget _buildLogin(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is LoginRouteArguments) {
      return LoginView(initialNotice: args.noticeMessage);
    }
    if (args is String && args.trim().isNotEmpty) {
      return LoginView(initialNotice: args);
    }
    return const LoginView();
  }

  static Widget _buildProfile(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ProfileRouteArguments) {
      return ProfileView(
        userEmail: args.userEmail,
        initialProfile: args.initialProfile,
        initialOffline: args.isOffline,
        initialVerifiedOnline: args.isVerifiedOnline,
        initialStatusMessage: args.statusMessage,
      );
    }
    if (args is StartupSessionResult) {
      return ProfileView(
        initialProfile: args.profile,
        initialOffline: args.isOffline,
        initialVerifiedOnline: args.isOnlineVerified,
        initialStatusMessage: args.message,
      );
    }
    final email = args is String ? args : null;
    return ProfileView(
      userEmail: email,
      initialVerifiedOnline: true,
    );
  }

  static Widget _buildAdminProductForm(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final product = args is AdminProductFormArguments
        ? args.product
        : (args is AdminProduct ? args : null);
    return AdminProductFormView(initialProduct: product);
  }

  static Widget _buildAdminCategoryForm(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final category = args is AdminCategoryFormArguments
        ? args.category
        : (args is AdminCategory ? args : null);
    return AdminCategoryFormView(initialCategory: category);
  }

  static Widget _buildAdminOrderDetail(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final fallbackId = AdminRepository.shared.orders.isNotEmpty
        ? AdminRepository.shared.orders.first.id
        : '#HK-2026-0142';
    final orderId = args is AdminOrderDetailArguments
        ? args.orderId
        : (args is String ? args : fallbackId);
    return AdminOrderDetailView(orderId: orderId);
  }

  static Widget _buildAdminChatRoom(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final fallbackId = AdminRepository.shared.chatThreads.isNotEmpty
        ? AdminRepository.shared.chatThreads.first.id
        : 'chat-budi';
    final threadId = args is AdminChatRoomArguments
        ? args.threadId
        : (args is String ? args : fallbackId);
    return AdminChatRoomView(threadId: threadId);
  }

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final builder = routes[settings.name];
    if (builder == null) return null;

    final args = settings.arguments;
    final fromSplash = (args is ProfileRouteArguments && args.fromSplash) ||
        (args is LoginRouteArguments && args.fromSplash) ||
        (args is HomeRouteArguments && args.fromSplash) ||
        (args is AdminHomeRouteArguments && args.fromSplash);

    if (fromSplash) {
      final customDuration = switch (args) {
        ProfileRouteArguments(:final transitionDuration) => transitionDuration,
        LoginRouteArguments(:final transitionDuration) => transitionDuration,
        HomeRouteArguments(:final transitionDuration) => transitionDuration,
        AdminHomeRouteArguments(:final transitionDuration) =>
          transitionDuration,
        _ => null,
      };

      return PageRouteBuilder<void>(
        settings: settings,
        transitionDuration:
            customDuration ?? const Duration(milliseconds: 380),
        reverseTransitionDuration:
            customDuration ?? const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(curve),
              child: child,
            ),
          );
        },
      );
    }

    // Perpindahan antar 5 tab utama Admin memakai fade singkat agar terasa seperti bottom bar native.
    if (_adminTabRoutes.contains(settings.name)) {
      return PageRouteBuilder<void>(
        settings: settings,
        transitionDuration: const Duration(milliseconds: 140),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          return FadeTransition(opacity: animation, child: child);
        },
      );
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: builder,
    );
  }
}