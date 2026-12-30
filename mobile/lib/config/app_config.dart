import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// API base URL ek jaygay change koro.
/// - Android emulator: http://10.0.2.2:8001/api/v1
/// - Windows / Web / local: http://127.0.0.1:8001/api/v1
/// - Real phone (same Wi-Fi): http://<tomar PC-r LAN IP>:8001/api/v1
///   (backend chalao: php artisan serve --host=0.0.0.0 --port=8001)
/// - Production: https://api.tomardomain.com/api/v1
class AppConfig {
  static String get apiBaseUrl {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8001/api/v1';
    }
    return 'http://127.0.0.1:8001/api/v1';
  }
}
