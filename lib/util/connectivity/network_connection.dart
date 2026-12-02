import 'package:connectivity_plus/connectivity_plus.dart';

abstract class NetworkConnection {
  Future<bool> get isDeviceConnected;
  Stream<bool> get listenToDeviceConnection;
}

class NetworkConnectionImpl implements NetworkConnection {
  NetworkConnectionImpl(this._connectivity);

  final Connectivity _connectivity;

  @override
  Future<bool> get isDeviceConnected async {
    final results = await _connectivity.checkConnectivity();
    return results.any((r) =>
        r == ConnectivityResult.mobile ||
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.ethernet);
  }

  @override
  Stream<bool> get listenToDeviceConnection =>
      _connectivity.onConnectivityChanged.map(
        (results) => results.any((r) =>
            r == ConnectivityResult.mobile ||
            r == ConnectivityResult.wifi ||
            r == ConnectivityResult.ethernet),
      );
}
