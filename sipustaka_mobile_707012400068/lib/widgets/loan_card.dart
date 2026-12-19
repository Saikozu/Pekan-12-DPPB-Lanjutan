import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/loan.dart';
import '../utils/helpers.dart';

class LoanCard extends StatelessWidget {
  final Loan loan;
  final bool isSaving;
  final VoidCallback onReturn;
  final VoidCallback onDelete;

  const LoanCard({
    super.key,
    required this.loan,
    required this.isSaving,
    required this.onReturn,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDipinjam = loan.isDipinjam;
    final statusColor = isDipinjam ? AppColors.warning : AppColors.success;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  loan.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Pinjaman #${loan.id}',
                style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Hapus peminjaman',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                onPressed: isSaving ? null : onDelete,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            loan.book?.judul ?? 'Buku #${loan.bookId}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          if (loan.book != null) ...[
            const SizedBox(height: 2),
            Text(
              loan.book!.penulis,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.textGrey,
              ),
              const SizedBox(width: 6),
              Text(
                'Pinjam: ${formatTanggal(loan.tanggalPinjam)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
              if (loan.tanggalKembali != null) ...[
                const SizedBox(width: 12),
                Text(
                  'Kembali: ${formatTanggal(loan.tanggalKembali)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                  ),
                ),
              ],
            ],
          ),
          if (isDipinjam) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : onReturn,
                icon: const Icon(Icons.assignment_return_rounded, size: 18),
                label: const Text('Kembalikan Buku'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
