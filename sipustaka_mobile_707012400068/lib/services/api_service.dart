import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/book.dart';
import '../models/loan.dart';
import '../models/upload_file.dart';
import '../models/user.dart';

// ============================================================
// API SERVICE SIPUSTAKA
// ============================================================
// Endpoint:
// - Auth  : POST /auth/register, POST /auth/login, GET /auth/me, POST /auth/logout
// - Books : GET /books, GET /books/{id}, GET /books/{id}/cover,
//           POST /books, POST /books/{id} (_method=PATCH), DELETE /books/{id}
// - Loans : GET /loans, POST /loans, GET /loans/{id},
//           PATCH /loans/{id}, DELETE /loans/{id}

class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 = server tidak dapat dihubungi

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;

  ApiService({http.Client? client}) : client = client ?? http.Client();

  // ----------------------------------------------------------
  // 1. TOKEN MANAGEMENT (SharedPreferences)
  // ----------------------------------------------------------
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  // ----------------------------------------------------------
  // 2. HELPERS
  // ----------------------------------------------------------
  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withToken) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw ApiException(
        'Tidak bisa terhubung ke server.\n'
        'Pastikan Laravel SiPustaka berjalan di ${ApiConfig.baseUrl}',
        0,
      );
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Terjadi kesalahan (kode ${response.statusCode})';
    if (data is Map && data['message'] == 'Unauthenticated.') {
      message = 'Sesi login habis, silakan login ulang';
    } else if (data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;
      message = errors.values.map((e) => (e as List).first).join('\n');
    } else if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    }
    throw ApiException(message, response.statusCode);
  }

  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? cover,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));

    final headers = await _headers(withToken: true);
    headers.remove('Content-Type');
    request.headers.addAll(headers);

    request.fields.addAll(fields);

    if (cover != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'cover',
        cover.bytes,
        filename: cover.name,
      ));
    }

    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  // ----------------------------------------------------------
  // 3. AUTENTIKASI
  // ----------------------------------------------------------
  Future<void> register(String name, String email, String password) async {
    await _send(() async => client.post(
          _url('/auth/register'),
          headers: await _headers(),
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
          }),
        ));
  }

  Future<User> login(String email, String password) async {
    final data = await _send(() async => client.post(
          _url('/auth/login'),
          headers: await _headers(),
          body: jsonEncode({'email': email, 'password': password}),
        ));

    await saveToken(data['access_token']);
    return User.fromJson(data['user']);
  }

  Future<User> getMe() async {
    final data = await _send(() async => client.get(
          _url('/auth/me'),
          headers: await _headers(withToken: true),
        ));
    return User.fromJson(data);
  }

  Future<void> logout() async {
    try {
      await _send(() async => client.post(
            _url('/auth/logout'),
            headers: await _headers(withToken: true),
          ));
    } finally {
      await removeToken();
    }
  }

  // ----------------------------------------------------------
  // 4. BOOKS (KATALOG BUKU)
  // ----------------------------------------------------------
  Future<List<Book>> getBooks() async {
    final data = await _send(() async => client.get(
          _url('/books'),
          headers: await _headers(),
        ));
    return (data as List).map((item) => Book.fromJson(item)).toList();
  }

  Future<Book> getBook(int id) async {
    final data = await _send(() async => client.get(
          _url('/books/$id'),
          headers: await _headers(),
        ));
    return Book.fromJson(data);
  }

  Future<Book> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    final data = await _send(() => _sendMultipart(
          '/books',
          {
            'judul': judul,
            'penulis': penulis,
            'penerbit': penerbit,
            'tahun_terbit': tahunTerbit,
            'stok': stok,
          },
          cover,
        ));
    return Book.fromJson(data);
  }

  Future<Book> updateBook({
    required int id,
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
    bool removeCover = false,
  }) async {
    final data = await _send(() => _sendMultipart(
          '/books/$id',
          {
            '_method': 'PATCH',
            'judul': judul,
            'penulis': penulis,
            'penerbit': penerbit,
            'tahun_terbit': tahunTerbit,
            'stok': stok,
            if (removeCover) 'remove_cover': '1',
          },
          cover,
        ));
    return Book.fromJson(data);
  }

  Future<void> deleteBook(int id) async {
    await _send(() async => client.delete(
          _url('/books/$id'),
          headers: await _headers(withToken: true),
        ));
  }

  // ----------------------------------------------------------
  // 5. LOANS (PEMINJAMAN)
  // ----------------------------------------------------------
  Future<List<Loan>> getLoans() async {
    final data = await _send(() async => client.get(
          _url('/loans'),
          headers: await _headers(withToken: true),
        ));
    return (data as List).map((item) => Loan.fromJson(item)).toList();
  }

  Future<Loan> getLoan(int id) async {
    final data = await _send(() async => client.get(
          _url('/loans/$id'),
          headers: await _headers(withToken: true),
        ));
    return Loan.fromJson(data);
  }

  Future<Loan> borrowBook(int bookId, {String? tanggalPinjam}) async {
    final data = await _send(() async => client.post(
          _url('/loans'),
          headers: await _headers(withToken: true),
          body: jsonEncode({
            'book_id': bookId,
            'tanggal_pinjam': ?tanggalPinjam,
          }),
        ));
    return Loan.fromJson(data);
  }

  Future<Loan> returnBook(int loanId) async {
    final data = await _send(() async => client.patch(
          _url('/loans/$loanId'),
          headers: await _headers(withToken: true),
          body: jsonEncode({'status': 'Dikembalikan'}),
        ));
    return Loan.fromJson(data);
  }

  Future<void> deleteLoan(int loanId) async {
    await _send(() async => client.delete(
          _url('/loans/$loanId'),
          headers: await _headers(withToken: true),
        ));
  }
}
