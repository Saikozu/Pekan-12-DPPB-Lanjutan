import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile11/main.dart';
import 'package:mobile11/models/upload_file.dart';
import 'package:mobile11/services/api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('HomePage displays guest greeting and posts from API', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/posts') && request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'user_id': 1,
              'title': 'Belajar Konsumsi API',
              'content': 'Isi artikel pengujian Flutter.',
              'file_name': null,
              'file_url': null,
              'created_at': '2026-11-14T10:00:00.000000Z',
              'updated_at': '2026-11-14T10:00:00.000000Z',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(MyApp(api: ApiService(client: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Tamu 👋'), findsOneWidget);
    expect(find.text('Belajar Konsumsi API'), findsOneWidget);
    expect(find.text('Tulis Post'), findsOneWidget);
    expect(find.byIcon(Icons.login_rounded), findsOneWidget);
  });

  test('ApiService parses login token, posts CRUD, and HTTP errors', () async {
    final mockClient = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/auth/login') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['password'] != 'praktikum123') {
          return http.Response(
            jsonEncode({'message': 'Email atau password salah'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'access_token': '1|testtoken',
            'user': {
              'id': 1,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/auth/register') && request.method == 'POST') {
        return http.Response(
          jsonEncode({'message': 'Email sudah terdaftar'}),
          409,
        );
      }

      if (path.endsWith('/posts') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 10,
            'user_id': 1,
            'title': 'Upload Dari Flutter',
            'content': 'Konten multipart',
            'file_name': 'foto.jpg',
            'file_url': 'http://192.168.1.7:8000/api/posts/10/file',
            'created_at': '2026-11-15T10:00:00.000000Z',
            'updated_at': '2026-11-15T10:00:00.000000Z',
          }),
          201,
        );
      }

      if (path.endsWith('/posts/99') && request.method == 'DELETE') {
        return http.Response(
          jsonEncode({
            'message': 'Anda tidak memiliki izin untuk mengubah post ini',
          }),
          403,
        );
      }

      return http.Response('{}', 404);
    });

    final api = ApiService(client: mockClient);

    // 1. Login gagal (401)
    expect(
      () => api.login('budi@example.com', 'salah'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
      ),
    );

    // 2. Login berhasil & simpan token
    final user = await api.login('budi@example.com', 'praktikum123');
    expect(user.name, 'Budi Santoso');
    expect(await api.getToken(), '1|testtoken');

    // 3. Register duplikat (409)
    expect(
      () => api.register('Budi', 'budi@example.com', 'praktikum123'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
      ),
    );

    // 4. Multipart createPost
    final created = await api.createPost(
      'Upload Dari Flutter',
      'Konten multipart',
      file: UploadFile(name: 'foto.jpg', bytes: Uint8List.fromList([1, 2, 3])),
    );
    expect(created.id, 10);
    expect(created.hasImage, true);

    // 5. Delete non-owned post (403)
    expect(
      () => api.deletePost(99),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
  });
}
