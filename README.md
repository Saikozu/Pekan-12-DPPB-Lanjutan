# SahabatWarga Mobile

Aplikasi Flutter yang menggunakan REST API Laravel SahabatWarga dari Modul 11.
Daftar post dan halaman detail menampilkan relasi post ke pemiliknya melalui
`user_id`; pengguna yang login dapat mengelola post miliknya.

## Fitur

- Login, registrasi, validasi sesi `/auth/me`, dan logout dengan bearer token.
- Daftar post, detail post, serta CRUD post (buat, baca, ubah, hapus).
- Unggah, ganti, dan hapus lampiran file pada post (multipart/form-data,
  maksimal 5 MB).
- State management dengan `AuthCubit` dan `PostCubit`.
- Token disimpan lokal menggunakan `shared_preferences`.

## Menjalankan aplikasi

1. Jalankan API Laravel pada komputer pengembangan:

   ```sh
   php artisan serve --host=0.0.0.0 --port=8000
   ```

2. Dari emulator Android, host API default adalah `10.0.2.2`. Jalankan:

   ```sh
   flutter pub get
   flutter run
   ```

3. Untuk HP fisik, sambungkan HP dan komputer ke jaringan yang sama, lalu
   gunakan alamat IPv4 komputer (cek dengan `ipconfig`):

   ```sh
   flutter run --dart-define=API_HOST=192.168.1.7
   ```

   Ganti alamat contoh dengan alamat komputer sendiri. Port dapat diubah
   menggunakan `--dart-define=API_PORT=8000`.

`API_HOST` dan `API_PORT` mengatur `http://<host>:<port>/api`. Pastikan firewall
mengizinkan koneksi ke port Laravel. Konfigurasi HTTP tanpa TLS hanya untuk
pengembangan lokal; gunakan HTTPS untuk deployment.

## Kontrak API yang digunakan

| Method | Endpoint | Keterangan |
|---|---|---|
| POST | `/auth/register` | Registrasi |
| POST | `/auth/login` | Login dan menerima `access_token` |
| GET | `/auth/me` | Memvalidasi token dan mengambil user |
| POST | `/auth/logout` | Mengakhiri sesi |
| GET | `/posts` | Daftar post |
| GET | `/posts/{id}` | Detail post |
| POST | `/posts` | Membuat post, multipart |
| POST | `/posts/{id}` | Update multipart dengan `_method=PATCH` |
| DELETE | `/posts/{id}` | Menghapus post |

Post memuat `user_id`, `title`, `content`, `file_name`, `file_url`,
`created_at`, dan `updated_at`. User memuat `id`, `name`, dan `email`.
Post hanya dapat diubah atau dihapus oleh pemilik yang cocok dengan `user_id`.

## Validasi dan uji perangkat

Jalankan pemeriksaan dan test tanpa memerlukan server API:

```sh
flutter analyze
flutter test
```

Uji alur pada emulator Android atau HP dengan server API aktif dan `API_HOST`
yang sesuai. `flutter devices` menampilkan perangkat yang terhubung.
