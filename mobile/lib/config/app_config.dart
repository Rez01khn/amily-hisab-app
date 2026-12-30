/// API base URL ek jaygay change koro.
/// - Android emulator: http://10.0.2.2:8000/api/v1
/// - Real phone (same Wi-Fi): http://<tomar PC-r LAN IP>:8000/api/v1
///   (backend chalao: php artisan serve --host=0.0.0.0 --port=8000)
/// - Production: https://api.tomardomain.com/api/v1
class AppConfig {
  static const String apiBaseUrl = 'http://10.0.2.2:8000/api/v1';
}
