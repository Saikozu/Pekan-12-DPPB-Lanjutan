import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sipustaka_mobile_707012400128/main.dart';
import 'package:sipustaka_mobile_707012400128/models/upload_file.dart';
import 'package:sipustaka_mobile_707012400128/services/api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('HomePage displays guest view, books, and hides Add FAB', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/books') && request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'judul': 'Clean Code',
              'penulis': 'Robert C. Martin',
              'penerbit': 'Prentice Hall',
              'tahun_terbit': 2008,
              'stok': 5,
              'cover_name': null,
              'cover_url': null,
              'created_at': '2026-11-25T10:00:00.000000Z',
              'updated_at': '2026-11-25T10:00:00.000000Z',
            },
          ]),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(MyApp(api: ApiService(client: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Tamu 👋'), findsOneWidget);
    expect(find.text('Clean Code'), findsOneWidget);
    expect(find.text('Stok: 5'), findsOneWidget);
    // Tambah Buku hanya muncul setelah login
    expect(find.text('Tambah Buku'), findsNothing);
    expect(find.byIcon(Icons.login_rounded), findsOneWidget);
  });

  test('SiPustaka ApiService handles auth, books cover, loans, and errors', () async {
    final mockClient = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/auth/login') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'access_token': '1|sipustakatoken',
            'user': {
              'id': 1,
              'name': 'Fadli Sugiardi',
              'email': 'fadli@sipustaka.ac.id',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/books') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 2,
            'judul': 'Flutter Modern',
            'penulis': 'Fadli',
            'penerbit': 'Telkom Press',
            'tahun_terbit': 2026,
            'stok': 3,
            'cover_name': 'cover.jpg',
            'cover_url': 'http://192.168.1.7:8000/api/books/2/cover',
          }),
          201,
        );
      }

      if (path.endsWith('/loans') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 10,
            'book_id': 2,
            'user_id': 1,
            'tanggal_pinjam': '2026-12-05',
            'tanggal_kembali': null,
            'status': 'Dipinjam',
          }),
          201,
        );
      }

      if (path.endsWith('/loans/99') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'message':
                'Anda tidak memiliki izin untuk mengubah atau mengakses peminjaman ini',
          }),
          403,
        );
      }

      return http.Response('{}', 404);
    });

    final api = ApiService(client: mockClient);

    final user = await api.login('fadli@sipustaka.ac.id', 'praktikum123');
    expect(user.name, 'Fadli Sugiardi');
    expect(await api.getToken(), '1|sipustakatoken');

    final book = await api.createBook(
      judul: 'Flutter Modern',
      penulis: 'Fadli',
      penerbit: 'Telkom Press',
      tahunTerbit: '2026',
      stok: '3',
      cover: UploadFile(name: 'cover.jpg', bytes: Uint8List.fromList([1, 2, 3])),
    );
    expect(book.id, 2);
    expect(book.hasCover, true);

    final loan = await api.borrowBook(2);
    expect(loan.status, 'Dipinjam');

    expect(
      () => api.getLoan(99),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
  });
}
