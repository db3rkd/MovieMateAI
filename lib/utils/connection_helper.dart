import 'package:connectivity_plus/connectivity_plus.dart';

/// Checks if the device has an active internet connection (Mobile, WiFi, or Ethernet).
/// Returns `true` if connected, `false` otherwise.
Future<bool> hasInternetConnection() async {
  final List<ConnectivityResult> connectivityResult = await (Connectivity()
      .checkConnectivity());

  if (connectivityResult.contains(ConnectivityResult.mobile) ||
      connectivityResult.contains(ConnectivityResult.wifi) ||
      connectivityResult.contains(ConnectivityResult.ethernet)) {
    return true;
  }

  return false;
}
