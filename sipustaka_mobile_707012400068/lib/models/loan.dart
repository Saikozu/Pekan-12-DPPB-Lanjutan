import 'book.dart';

// ============================================================
// MODEL LOAN (PEMINJAMAN BUKU)
// ============================================================

class Loan {
  final int id;
  final int bookId;
  final int userId;
  final DateTime? tanggalPinjam;
  final DateTime? tanggalKembali;
  final String status; // "Dipinjam" / "Dikembalikan"
  final Book? book;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.status,
    this.tanggalPinjam,
    this.tanggalKembali,
    this.book,
    this.createdAt,
    this.updatedAt,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: int.parse(json['id'].toString()),
      bookId: int.parse(json['book_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      tanggalPinjam: DateTime.tryParse(json['tanggal_pinjam'] ?? ''),
      tanggalKembali: DateTime.tryParse(json['tanggal_kembali'] ?? ''),
      status: json['status'] ?? 'Dipinjam',
      book: json['book'] is Map<String, dynamic>
          ? Book.fromJson(json['book'] as Map<String, dynamic>)
          : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '')?.toLocal(),
    );
  }

  bool get isDipinjam => status == 'Dipinjam';
}
