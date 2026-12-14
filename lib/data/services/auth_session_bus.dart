import 'dart:async';

/// Event yang dipancarkan ketika sesi autentikasi pengguna berakhir (HTTP 401).
class AuthSessionExpiredEvent {
  const AuthSessionExpiredEvent({
    required this.message,
    required this.occurredAt,
  });

  final String message;
  final DateTime occurredAt;
}

/// Event bus broadcast untuk menyiarkan kedaluwarsa sesi autentikasi secara global.
class AuthSessionBus {
  AuthSessionBus({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  static const String defaultExpiredMessage =
      'Sesi login Anda telah berakhir. Silakan masuk kembali.';

  static final AuthSessionBus shared = AuthSessionBus();

  final DateTime Function() _nowProvider;
  final StreamController<AuthSessionExpiredEvent> _controller =
      StreamController<AuthSessionExpiredEvent>.broadcast();

  Stream<AuthSessionExpiredEvent> get stream => _controller.stream;

  void notifySessionExpired(String message) {
    if (_controller.isClosed) return;
    final resolvedMessage =
        message.trim().isEmpty ? defaultExpiredMessage : message;
    _controller.add(
      AuthSessionExpiredEvent(
        message: resolvedMessage,
        occurredAt: _nowProvider(),
      ),
    );
  }

  Future<void> dispose() => _controller.close();
}
