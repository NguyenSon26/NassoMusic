import 'dart:async';
import 'dart:io';

class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  /// Fast, reliable check for active internet connection using parallel DNS + direct IP socket probes.
  /// Avoids false negatives if single-host DNS lookup slows down on Android / emulators.
  Future<bool> hasInternetConnection() async {
    Future<bool> checkLookup(String host) async {
      try {
        final result = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 3));
        return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {
        return false;
      }
    }

    Future<bool> checkSocket(String ip, int port) async {
      Socket? socket;
      try {
        socket = await Socket.connect(
          ip,
          port,
          timeout: const Duration(seconds: 2),
        );
        return true;
      } catch (_) {
        return false;
      } finally {
        socket?.destroy();
      }
    }

    final checks = [
      checkLookup('youtube.com'),
      checkLookup('google.com'),
      checkSocket('1.1.1.1', 443),
      checkSocket('8.8.8.8', 53),
    ];

    final completer = Completer<bool>();
    int remaining = checks.length;

    for (final future in checks) {
      future.then((ok) {
        if (ok && !completer.isCompleted) {
          completer.complete(true);
        } else {
          remaining--;
          if (remaining == 0 && !completer.isCompleted) {
            completer.complete(false);
          }
        }
      });
    }

    return completer.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => false,
    );
  }
}
