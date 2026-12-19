import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../models/book.dart';
import '../utils/helpers.dart';
import '../widgets/gradient_button.dart';
import 'book_form_page.dart';

class BookDetailPage extends StatelessWidget {
  final Book book;

  const BookDetailPage({super.key, required this.book});

  Future<void> _confirmDelete(BuildContext context, Book current) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: AppColors.danger,
          size: 48,
        ),
        title: const Text('Hapus Buku?'),
        content: Text(
          '"${current.judul}" akan dihapus permanen beserta sampulnya.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true || !context.mounted) return;

    final success = await context.read<BookCubit>().deleteBook(current.id);
    if (success && context.mounted) Navigator.pop(context);
  }

  Future<void> _borrowBook(BuildContext context, Book current) async {
    final loanCubit = context.read<LoanCubit>();
    final bookCubit = context.read<BookCubit>();

    final success = await loanCubit.borrowBook(current.id);
    if (success) {
      await bookCubit.loadBookDetail(current.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookCubit, BookState>(
      builder: (context, bookState) {
        final current = bookState.books.firstWhere(
          (b) => b.id == book.id,
          orElse: () => book,
        );
        final isLoggedIn = context.watch<AuthCubit>().state.isLoggedIn;

        return Scaffold(
          body: Column(
            children: [
              _buildHeader(context, current, isLoggedIn),
              if (bookState.isSaving) const LinearProgressIndicator(),
              Expanded(child: _buildBody(context, current, isLoggedIn)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, Book current, bool isLoggedIn) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, topPadding + 8, 12, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CircleButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              const Spacer(),
              // Tombol Ubah & Hapus buku hanya muncul setelah login
              if (isLoggedIn) ...[
                _CircleButton(
                  icon: Icons.edit_rounded,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookFormPage(book: current),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _CircleButton(
                  icon: Icons.delete_rounded,
                  onTap: () => _confirmDelete(context, current),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Buku #${current.id} • Stok ${current.stok}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  current.judul,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  current.penulis,
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, Book current, bool isLoggedIn) {
    return RefreshIndicator(
      onRefresh: () => context.read<BookCubit>().loadBookDetail(current.id),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (current.hasCover) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: () => openUrl(current.coverUrl!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        current.coverImageUrl,
                        height: 240,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const SizedBox(
                            height: 240,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                        errorBuilder: (_, _, _) => const SizedBox(
                          height: 140,
                          child: Center(
                            child: Icon(
                              Icons.broken_image_rounded,
                              size: 48,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => openUrl(current.coverUrl!),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(current.coverName ?? 'Buka Sampul'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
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
                const Text(
                  'Informasi Buku',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const Divider(height: 24),
                _InfoRow(label: 'Penulis', value: current.penulis),
                _InfoRow(label: 'Penerbit', value: current.penerbit),
                _InfoRow(
                  label: 'Tahun Terbit',
                  value: '${current.tahunTerbit}',
                ),
                _InfoRow(
                  label: 'Ketersediaan',
                  value: current.stok > 0
                      ? '${current.stok} eksemplar tersedia'
                      : 'Stok habis',
                ),
              ],
            ),
          ),

          if (isLoggedIn) ...[
            const SizedBox(height: 24),
            BlocBuilder<LoanCubit, LoanState>(
              builder: (context, loanState) {
                return GradientButton(
                  text: current.stok > 0 ? 'Pinjam Buku Ini' : 'Stok Habis',
                  icon: Icons.bookmark_add_rounded,
                  isLoading: loanState.isSaving,
                  onPressed: current.stok > 0
                      ? () => _borrowBook(context, current)
                      : null,
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'Login untuk meminjam atau mengelola data buku.',
                style: TextStyle(color: AppColors.textGrey, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textGrey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
      ),
    );
  }
}
