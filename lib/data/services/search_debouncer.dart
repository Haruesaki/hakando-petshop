import 'dart:async';

/// Utilitas debouncer untuk menunda eksekusi aksi pencarian hingga jeda input berakhir.
class SearchDebouncer {
  SearchDebouncer({
    this.delay = const Duration(milliseconds: 400),
  });

  final Duration delay;
  Timer? _timer;
  bool _disposed = false;

  /// Menandakan apakah terdapat timer debounce yang sedang aktif menunggu eksekusi.
  bool get isActive => _timer?.isActive ?? false;

  /// Menjadwalkan [action] setelah [delay] dan membatalkan timer sebelumnya jika aktif.
  void run(void Function() action) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () {
      _timer = null;
      if (_disposed) return;
      action();
    });
  }

  /// Membatalkan timer yang sedang aktif tanpa men-dispose debouncer.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  /// Menandai debouncer sebagai disposed dan membatalkan timer aktif.
  void dispose() {
    _disposed = true;
    cancel();
  }
}
