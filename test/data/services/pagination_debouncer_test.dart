import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/models/api_parsing.dart';
import 'package:hakando/data/services/api_client.dart';
import 'package:hakando/data/services/paginated_catalog_loader.dart';
import 'package:hakando/data/services/search_debouncer.dart';

void main() {
  group('SearchDebouncer', () {
    test('memiliki delay default 400ms dan status awal tidak aktif', () {
      final debouncer = SearchDebouncer();
      addTearDown(debouncer.dispose);

      expect(debouncer.delay, const Duration(milliseconds: 400));
      expect(debouncer.isActive, isFalse);
    });

    test('panggilan run beruntun dalam jendela delay hanya mengeksekusi panggilan terakhir', () async {
      final debouncer = SearchDebouncer(
        delay: const Duration(milliseconds: 40),
      );
      addTearDown(debouncer.dispose);

      final executed = <String>[];

      debouncer.run(() => executed.add('kucing'));
      expect(debouncer.isActive, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 15));
      debouncer.run(() => executed.add('kucing anggora'));
      expect(debouncer.isActive, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 15));
      debouncer.run(() => executed.add('kucing persia'));
      expect(debouncer.isActive, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(executed, ['kucing persia']);
      expect(debouncer.isActive, isFalse);
    });

    test('cancel membatalkan timer aktif dan mencegah eksekusi aksi', () async {
      final debouncer = SearchDebouncer(
        delay: const Duration(milliseconds: 40),
      );
      addTearDown(debouncer.dispose);

      var callCount = 0;
      debouncer.run(() => callCount++);
      expect(debouncer.isActive, isTrue);

      debouncer.cancel();
      expect(debouncer.isActive, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(callCount, 0);
    });

    test('dispose membatalkan timer aktif dan mengabaikan panggilan run berikutnya', () async {
      final debouncer = SearchDebouncer(
        delay: const Duration(milliseconds: 40),
      );

      var callCount = 0;
      debouncer.run(() => callCount++);
      expect(debouncer.isActive, isTrue);

      debouncer.dispose();
      expect(debouncer.isActive, isFalse);

      debouncer.run(() => callCount++);
      expect(debouncer.isActive, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(callCount, 0);
    });
  });

  group('PaginatedCatalogLoader', () {
    test('state awal kosong dengan daftar items unmodifiable', () {
      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          return const PaginatedPage<String>(
            items: <String>[],
            pagination: PaginationDto(),
          );
        },
      );
      addTearDown(loader.dispose);

      expect(loader.items, isEmpty);
      expect(() => loader.items.add('ilegal'), throwsUnsupportedError);
      expect(loader.pagination.currentPage, 1);
      expect(loader.pagination.lastPage, 1);
      expect(loader.isLoadingInitial, isFalse);
      expect(loader.isLoadingMore, isFalse);
      expect(loader.isRefreshing, isFalse);
      expect(loader.hasInitialized, isFalse);
      expect(loader.hasMore, isFalse);
      expect(loader.errorMessage, isNull);
      expect(loader.isEmpty, isFalse);
    });

    test('loadInitial memuat halaman 1 dan mengaktifkan hasMore saat currentPage < lastPage', () async {
      final recordedCalls = <(int, bool)>[];
      final loadingStates = <bool>[];

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          recordedCalls.add((page, forceRefresh));
          return const PaginatedPage<String>(
            items: <String>['Produk 1', 'Produk 2'],
            pagination: PaginationDto(
              currentPage: 1,
              perPage: 2,
              total: 5,
              lastPage: 3,
            ),
          );
        },
      );
      addTearDown(loader.dispose);

      loader.addListener(() {
        loadingStates.add(loader.isLoadingInitial);
      });

      await loader.loadInitial();

      expect(recordedCalls, [(1, false)]);
      expect(loadingStates, [true, false]);
      expect(loader.hasInitialized, isTrue);
      expect(loader.isLoadingInitial, isFalse);
      expect(loader.items, ['Produk 1', 'Produk 2']);
      expect(loader.pagination.currentPage, 1);
      expect(loader.pagination.lastPage, 3);
      expect(loader.hasMore, isTrue);
      expect(loader.isEmpty, isFalse);
      expect(loader.errorMessage, isNull);
    });

    test('loadInitial dengan hasil kosong menandai isEmpty bernilai true', () async {
      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          return const PaginatedPage<String>(
            items: <String>[],
            pagination: PaginationDto(
              currentPage: 1,
              perPage: 10,
              total: 0,
              lastPage: 1,
            ),
          );
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();

      expect(loader.hasInitialized, isTrue);
      expect(loader.items, isEmpty);
      expect(loader.hasMore, isFalse);
      expect(loader.isEmpty, isTrue);
      expect(loader.errorMessage, isNull);
    });

    test('loadMore memuat halaman 2, mengabaikan double-call saat loading, dan berhenti di lastPage', () async {
      final page2Completer = Completer<PaginatedPage<String>>();
      final recordedPages = <int>[];

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          recordedPages.add(page);
          if (page == 1) {
            return const PaginatedPage<String>(
              items: <String>['A', 'B'],
              pagination: PaginationDto(
                currentPage: 1,
                perPage: 2,
                total: 4,
                lastPage: 2,
              ),
            );
          }
          return page2Completer.future;
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();
      expect(loader.hasMore, isTrue);

      final firstLoadMore = loader.loadMore();
      expect(loader.isLoadingMore, isTrue);

      // Panggilan ganda saat isLoadingMore masih true harus diabaikan.
      await loader.loadMore();
      expect(recordedPages, [1, 2]);

      page2Completer.complete(
        const PaginatedPage<String>(
          items: <String>['C', 'D'],
          pagination: PaginationDto(
            currentPage: 2,
            perPage: 2,
            total: 4,
            lastPage: 2,
          ),
        ),
      );
      await firstLoadMore;

      expect(loader.isLoadingMore, isFalse);
      expect(loader.items, ['A', 'B', 'C', 'D']);
      expect(loader.pagination.currentPage, 2);
      expect(loader.hasMore, isFalse);

      // Saat currentPage == lastPage, loadMore tidak memicu fetch baru.
      await loader.loadMore();
      expect(recordedPages, [1, 2]);
    });

    test('refresh memanggil halaman 1 dengan forceRefresh true dan mengganti daftar lama', () async {
      final recordedCalls = <(int, bool)>[];
      var generation = 0;

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          recordedCalls.add((page, forceRefresh));
          generation++;
          if (generation == 1) {
            return const PaginatedPage<String>(
              items: <String>['Lama 1', 'Lama 2'],
              pagination: PaginationDto(
                currentPage: 1,
                perPage: 2,
                total: 4,
                lastPage: 2,
              ),
            );
          }
          return const PaginatedPage<String>(
            items: <String>['Baru 1'],
            pagination: PaginationDto(
              currentPage: 1,
              perPage: 2,
              total: 1,
              lastPage: 1,
            ),
          );
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();
      expect(loader.items, ['Lama 1', 'Lama 2']);
      expect(loader.hasMore, isTrue);

      await loader.refresh();

      expect(recordedCalls, [(1, false), (1, true)]);
      expect(loader.isRefreshing, isFalse);
      expect(loader.hasInitialized, isTrue);
      expect(loader.items, ['Baru 1']);
      expect(loader.hasMore, isFalse);
    });

    test('anti-race condition: refresh saat loadMore pending mengabaikan hasil loadMore lama', () async {
      final staleLoadMoreCompleter = Completer<PaginatedPage<String>>();
      final refreshCompleter = Completer<PaginatedPage<String>>();

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          if (forceRefresh) {
            return refreshCompleter.future;
          }
          if (page == 1) {
            return const PaginatedPage<String>(
              items: <String>['Awal 1', 'Awal 2'],
              pagination: PaginationDto(
                currentPage: 1,
                perPage: 2,
                total: 6,
                lastPage: 3,
              ),
            );
          }
          return staleLoadMoreCompleter.future;
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();

      final staleLoadMoreFuture = loader.loadMore();
      expect(loader.isLoadingMore, isTrue);

      final refreshFuture = loader.refresh();
      expect(loader.isRefreshing, isTrue);
      expect(loader.isLoadingMore, isFalse);

      refreshCompleter.complete(
        const PaginatedPage<String>(
          items: <String>['Segar 1'],
          pagination: PaginationDto(
            currentPage: 1,
            perPage: 2,
            total: 1,
            lastPage: 1,
          ),
        ),
      );
      await refreshFuture;

      expect(loader.items, ['Segar 1']);
      expect(loader.hasMore, isFalse);
      expect(loader.isRefreshing, isFalse);

      // Hasil loadMore lama tiba terlambat dan harus diabaikan sepenuhnya.
      staleLoadMoreCompleter.complete(
        const PaginatedPage<String>(
          items: <String>['Usang 3', 'Usang 4'],
          pagination: PaginationDto(
            currentPage: 2,
            perPage: 2,
            total: 6,
            lastPage: 3,
          ),
        ),
      );
      await staleLoadMoreFuture;

      expect(loader.items, ['Segar 1']);
      expect(loader.pagination.currentPage, 1);
      expect(loader.hasMore, isFalse);
      expect(loader.errorMessage, isNull);
    });

    test('anti-race condition: loadInitial saat loadMore pending mengabaikan hasil dan error loadMore lama', () async {
      final staleLoadMoreCompleter = Completer<PaginatedPage<String>>();
      final newInitialCompleter = Completer<PaginatedPage<String>>();
      var initialCallCount = 0;

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          if (page == 1) {
            initialCallCount++;
            if (initialCallCount == 1) {
              return const PaginatedPage<String>(
                items: <String>['Katalog A'],
                pagination: PaginationDto(
                  currentPage: 1,
                  perPage: 1,
                  total: 2,
                  lastPage: 2,
                ),
              );
            }
            return newInitialCompleter.future;
          }
          return staleLoadMoreCompleter.future;
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();
      final staleLoadMoreFuture = loader.loadMore();

      final newInitialFuture = loader.loadInitial();
      expect(loader.isLoadingInitial, isTrue);
      expect(loader.isLoadingMore, isFalse);

      // Bahkan jika loadMore lama selesai lebih dulu dengan error, tidak boleh mengubah state.
      staleLoadMoreCompleter.completeError(
        const ApiException('Error usang dari halaman 2', statusCode: 500),
      );
      await staleLoadMoreFuture;

      expect(loader.isLoadingInitial, isTrue);
      expect(loader.errorMessage, isNull);

      newInitialCompleter.complete(
        const PaginatedPage<String>(
          items: <String>['Katalog B'],
          pagination: PaginationDto(
            currentPage: 1,
            perPage: 1,
            total: 1,
            lastPage: 1,
          ),
        ),
      );
      await newInitialFuture;

      expect(loader.isLoadingInitial, isFalse);
      expect(loader.items, ['Katalog B']);
      expect(loader.errorMessage, isNull);
      expect(loader.hasMore, isFalse);
    });

    test('clear mereset state ke awal dan membatalkan efek permintaan pending', () async {
      final pendingCompleter = Completer<PaginatedPage<String>>();
      var callCount = 0;

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) {
          callCount++;
          if (callCount == 1) {
            return Future<PaginatedPage<String>>.value(
              const PaginatedPage<String>(
                items: <String>['Item 1'],
                pagination: PaginationDto(
                  currentPage: 1,
                  perPage: 1,
                  total: 2,
                  lastPage: 2,
                ),
              ),
            );
          }
          return pendingCompleter.future;
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();
      final pendingLoadMore = loader.loadMore();

      loader.clear();

      expect(loader.items, isEmpty);
      expect(loader.hasInitialized, isFalse);
      expect(loader.hasMore, isFalse);
      expect(loader.isLoadingInitial, isFalse);
      expect(loader.isLoadingMore, isFalse);
      expect(loader.isRefreshing, isFalse);
      expect(loader.errorMessage, isNull);

      pendingCompleter.complete(
        const PaginatedPage<String>(
          items: <String>['Item 2'],
          pagination: PaginationDto(
            currentPage: 2,
            perPage: 1,
            total: 2,
            lastPage: 2,
          ),
        ),
      );
      await pendingLoadMore;

      expect(loader.items, isEmpty);
      expect(loader.hasInitialized, isFalse);
    });

    test('error handling menangkap ApiException ke errorMessage tanpa crash', () async {
      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) async {
          throw const ApiException(
            'Koneksi ke server katalog terputus',
            statusCode: 503,
            isNetworkError: true,
          );
        },
      );
      addTearDown(loader.dispose);

      await loader.loadInitial();

      expect(loader.isLoadingInitial, isFalse);
      expect(loader.hasInitialized, isFalse);
      expect(loader.items, isEmpty);
      expect(loader.errorMessage, 'Koneksi ke server katalog terputus');
      expect(loader.isEmpty, isFalse);
    });

    test('dispose saat request pending aman dan tidak memanggil notifyListeners setelah disposed', () async {
      final pendingCompleter = Completer<PaginatedPage<String>>();
      var notifyCount = 0;

      final loader = PaginatedCatalogLoader<String>(
        fetchPage: (page, {forceRefresh = false}) => pendingCompleter.future,
      );
      loader.addListener(() {
        notifyCount++;
      });

      final future = loader.loadInitial();
      expect(notifyCount, 1);

      loader.dispose();
      pendingCompleter.complete(
        const PaginatedPage<String>(
          items: <String>['Terlambat'],
          pagination: PaginationDto(
            currentPage: 1,
            perPage: 1,
            total: 1,
            lastPage: 1,
          ),
        ),
      );

      await expectLater(future, completes);
      expect(notifyCount, 1);
    });
  });
}
