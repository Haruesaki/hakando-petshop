import 'package:connectivity_plus/connectivity_plus.dart';

/// Layanan pemantau status konektivitas jaringan (offline <-> online).
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _isConnectedResult(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<bool> hasNetworkConnection() async {
    final results = await _connectivity.checkConnectivity();
    return _isConnectedResult(results);
  }

  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged
        .map(_isConnectedResult)
        .distinct();
  }
}
