import 'package:flutter/foundation.dart';

import '../models/api_parsing.dart';
import 'api_client.dart';

/// Wadah satu halaman hasil katalog beserta metadata paginasi.
class PaginatedPage<T> {
  const PaginatedPage({
    required this.items,
    required this.pagination,
  });

  final List<T> items;
  final PaginationDto pagination;
}

/// Kontrak fungsi pengambil satu halaman data katalog.
typedef PaginatedPageFetcher<T> = Future<PaginatedPage<T>> Function(
  int page, {
  bool forceRefresh,
});

/// Controller state paginasi katalog di lapisan data dengan proteksi race-condition.
class PaginatedCatalogLoader<T> extends ChangeNotifier {
  PaginatedCatalogLoader({
    required this._fetchPage,
  });

  final PaginatedPageFetcher<T> _fetchPage;

  final List<T> _items = <T>[];
  PaginationDto _pagination = const PaginationDto();
  bool _isLoadingInitial = false;
  bool _isLoadingMore = false;
  bool _isRefreshing = false;
  bool _hasInitialized = false;
  String? _errorMessage;
  bool _disposed = false;
  int _requestEpoch = 0;

  /// Daftar item yang telah dimuat secara unmodifiable.
  List<T> get items => List<T>.unmodifiable(_items);

  /// Metadata paginasi terkini.
  PaginationDto get pagination => _pagination;

  bool get isLoadingInitial => _isLoadingInitial;

  bool get isLoadingMore => _isLoadingMore;

  bool get isRefreshing => _isRefreshing;

  bool get hasInitialized => _hasInitialized;

  /// Menandakan apakah masih terdapat halaman berikutnya setelah inisialisasi awal.
  bool get hasMore => _hasInitialized && _pagination.hasNextPage;

  String? get errorMessage => _errorMessage;

  /// Menandakan hasil inisialisasi berhasil namun daftar item kosong.
  bool get isEmpty => _hasInitialized && _items.isEmpty && _errorMessage == null;

  /// Memuat halaman pertama secara awal dan mengabaikan hasil permintaan yang usang.
  Future<void> loadInitial() => _loadFirstPage(isRefresh: false);

  /// Memuat halaman berikutnya apabila tersedia dan tidak ada proses muat yang berjalan.
  Future<void> loadMore() async {
    if (_disposed ||
        !_hasInitialized ||
        !hasMore ||
        _isLoadingInitial ||
        _isLoadingMore ||
        _isRefreshing) {
      return;
    }

    final epoch = _requestEpoch;
    _isLoadingMore = true;
    _errorMessage = null;
    _safeNotify();

    await _runGuardedRequest(
      epoch: epoch,
      request: () => _fetchPage(
        _pagination.currentPage + 1,
        forceRefresh: false,
      ),
      onSuccess: (pageResult) {
        _items.addAll(pageResult.items);
        _pagination = pageResult.pagination;
      },
      onFinalize: () {
        _isLoadingMore = false;
      },
    );
  }

  /// Memuat ulang halaman pertama dengan `forceRefresh: true` dan mengganti daftar lama.
  Future<void> refresh() => _loadFirstPage(isRefresh: true);

  /// Mengatur ulang seluruh state ke kondisi awal dan membatalkan efek permintaan berjalan.
  void clear() {
    if (_disposed) return;

    _requestEpoch++;
    _items.clear();
    _pagination = const PaginationDto();
    _isLoadingInitial = false;
    _isLoadingMore = false;
    _isRefreshing = false;
    _hasInitialized = false;
    _errorMessage = null;
    _safeNotify();
  }

  Future<void> _loadFirstPage({required bool isRefresh}) async {
    if (_disposed) return;

    final epoch = ++_requestEpoch;
    _isLoadingInitial = !isRefresh;
    _isRefreshing = isRefresh;
    _isLoadingMore = false;
    _errorMessage = null;
    _safeNotify();

    await _runGuardedRequest(
      epoch: epoch,
      request: () => _fetchPage(1, forceRefresh: isRefresh),
      onSuccess: (pageResult) {
        _items
          ..clear()
          ..addAll(pageResult.items);
        _pagination = pageResult.pagination;
        _hasInitialized = true;
      },
      onFinalize: () {
        if (isRefresh) {
          _isRefreshing = false;
        } else {
          _isLoadingInitial = false;
        }
      },
    );
  }

  Future<void> _runGuardedRequest({
    required int epoch,
    required Future<PaginatedPage<T>> Function() request,
    required void Function(PaginatedPage<T> pageResult) onSuccess,
    required VoidCallback onFinalize,
  }) async {
    try {
      final pageResult = await request();
      if (_disposed || epoch != _requestEpoch) return;
      onSuccess(pageResult);
    } on ApiException catch (error) {
      if (_disposed || epoch != _requestEpoch) return;
      _errorMessage = error.message;
    } catch (error) {
      if (_disposed || epoch != _requestEpoch) return;
      final message = error.toString().trim();
      _errorMessage =
          message.isEmpty ? 'Terjadi kesalahan saat memuat data.' : message;
    } finally {
      if (!_disposed && epoch == _requestEpoch) {
        onFinalize();
        _safeNotify();
      }
    }
  }

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestEpoch++;
    super.dispose();
  }
}
