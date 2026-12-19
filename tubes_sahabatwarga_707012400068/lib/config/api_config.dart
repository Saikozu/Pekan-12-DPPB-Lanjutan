// ============================================================
// KONFIGURASI ALAMAT API
// ============================================================
// Jalankan Laravel dengan perintah:
//   php artisan serve --host=0.0.0.0 --port=8000
//
// Atur host tanpa mengubah source dengan --dart-define=API_HOST=...
// Emulator Android memakai 10.0.2.2 untuk mengakses host komputer.

class ApiConfig {
  static const String host = String.fromEnvironment(
    'API_HOST',
    defaultValue: '10.0.2.2',
  );
  static const String port = String.fromEnvironment(
    'API_PORT',
    defaultValue: '8000',
  );

  static const String baseUrl = 'http://$host:$port/api';
}
