import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

void showMessage(String text, {bool isError = false}) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : AppColors.success,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}

// ------------------------------------------------------------
// FILE SAMPUL BUKU
// ------------------------------------------------------------

const allowedCoverExtensions = ['jpg', 'jpeg', 'png'];

/// Batas ukuran sampul buku: 2 MB (sesuai max:2048 di Laravel SiPustaka)
const maxCoverSize = 2 * 1024 * 1024;

String fileExtension(String fileName) {
  if (!fileName.contains('.')) return '';
  return fileName.split('.').last.toLowerCase();
}

bool isImageCover(String fileName) {
  return allowedCoverExtensions.contains(fileExtension(fileName));
}

Future<void> openUrl(String url) async {
  final success = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!success) showMessage('Tidak bisa membuka file', isError: true);
}

String formatTanggal(DateTime? date) {
  if (date == null) return '-';

  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${bulan[date.month - 1]} ${date.year}';
}
