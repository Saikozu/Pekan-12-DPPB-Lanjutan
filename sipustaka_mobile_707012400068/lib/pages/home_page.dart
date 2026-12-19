import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../models/loan.dart';
import '../models/user.dart';
import '../widgets/book_card.dart';
import '../widgets/home_header.dart';
import '../widgets/info_view.dart';
import '../widgets/loan_card.dart';
import 'book_detail_page.dart';
import 'book_form_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _openAddBook() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BookFormPage()),
    );
  }

  void _showProfile(User user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppColors.mainGradient,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                user.email,
                style: const TextStyle(color: AppColors.textGrey),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    context.read<AuthCubit>().logout();
                    context.read<LoanCubit>().clearLoans();
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCheckLoanDialog() async {
    final idController = TextEditingController();
    final id = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cek ID Peminjaman'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan ID peminjaman untuk menguji hak akses (403 Forbidden jika milik pengguna lain).',
              style: TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: idController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ID Peminjaman (misal: 1)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(idController.text.trim());
              Navigator.pop(dialogContext, parsed);
            },
            child: const Text('Cek Akses'),
          ),
        ],
      ),
    );

    if (id != null && mounted) {
      await context.read<LoanCubit>().checkLoanById(id);
    }
  }

  Future<void> _returnLoan(Loan loan) async {
    final loanCubit = context.read<LoanCubit>();
    final bookCubit = context.read<BookCubit>();
    final ok = await loanCubit.returnBook(loan.id);
    if (ok) await bookCubit.loadBooks();
  }

  Future<void> _deleteLoan(Loan loan) async {
    final loanCubit = context.read<LoanCubit>();
    final bookCubit = context.read<BookCubit>();
    final ok = await loanCubit.deleteLoan(loan.id);
    if (ok) await bookCubit.loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        return BlocBuilder<BookCubit, BookState>(
          builder: (context, bookState) {
            return BlocBuilder<LoanCubit, LoanState>(
              builder: (context, loanState) {
                final user = authState.user;
                final activeLoanCount =
                    loanState.loans.where((l) => l.isDipinjam).length;

                return Scaffold(
                  // Tambah buku hanya muncul setelah login pada tab Katalog
                  floatingActionButton: authState.isLoggedIn && _tabIndex == 0
                      ? FloatingActionButton.extended(
                          onPressed: _openAddBook,
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tambah Buku'),
                        )
                      : null,
                  body: Column(
                    children: [
                      HomeHeader(
                        user: user,
                        isChecking: authState.isChecking,
                        totalBook: bookState.books.length,
                        activeLoan: activeLoanCount,
                        onLoginTap: _openLogin,
                        onProfileTap: () => _showProfile(user!),
                      ),
                      Expanded(
                        child: _tabIndex == 0
                            ? _buildBookList(bookState)
                            : _buildLoanList(authState, loanState),
                      ),
                    ],
                  ),
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (index) {
                      setState(() => _tabIndex = index);
                      if (index == 1 && authState.isLoggedIn) {
                        context.read<LoanCubit>().loadLoans();
                      }
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: 'Katalog Buku',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bookmark_border_rounded),
                        selectedIcon: Icon(Icons.bookmark_rounded),
                        label: 'Peminjaman',
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBookList(BookState state) {
    final bookCubit = context.read<BookCubit>();

    if (state.isLoading && state.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorText != null && state.books.isEmpty) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Oops, gagal terhubung',
        subtitle: state.errorText!,
        buttonText: 'Coba Lagi',
        onPressed: bookCubit.loadBooks,
      );
    }

    if (state.books.isEmpty) {
      return RefreshIndicator(
        onRefresh: bookCubit.loadBooks,
        child: ListView(
          children: const [
            SizedBox(height: 40),
            InfoView(
              icon: Icons.menu_book_outlined,
              title: 'Belum ada buku',
              subtitle: 'Login untuk menambahkan koleksi buku perpustakaan.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: bookCubit.loadBooks,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        itemCount: state.books.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Katalog Buku 📚',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            );
          }

          final book = state.books[index - 1];
          return BookCard(
            book: book,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BookDetailPage(book: book)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoanList(AuthState authState, LoanState loanState) {
    if (!authState.isLoggedIn) {
      return InfoView(
        icon: Icons.lock_outline_rounded,
        title: 'Perlu Login',
        subtitle:
            'Silakan login terlebih dahulu untuk melihat dan mengelola peminjaman buku Anda.',
        buttonText: 'Login Sekarang',
        onPressed: _openLogin,
      );
    }

    final loanCubit = context.read<LoanCubit>();

    if (loanState.isLoading && loanState.loans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (loanState.errorText != null && loanState.loans.isEmpty) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat peminjaman',
        subtitle: loanState.errorText!,
        buttonText: 'Coba Lagi',
        onPressed: loanCubit.loadLoans,
      );
    }

    return RefreshIndicator(
      onRefresh: loanCubit.loadLoans,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Peminjaman Saya 📖',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _showCheckLoanDialog,
                icon: const Icon(Icons.manage_search_rounded, size: 18),
                label: const Text('Cek ID'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (loanState.loans.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: InfoView(
                icon: Icons.bookmark_border_rounded,
                title: 'Belum ada peminjaman',
                subtitle:
                    'Buka salah satu buku di Katalog Buku lalu ketuk Pinjam Buku Ini.',
              ),
            )
          else
            ...loanState.loans.map(
              (loan) => LoanCard(
                loan: loan,
                isSaving: loanState.isSaving,
                onReturn: () => _returnLoan(loan),
                onDelete: () => _deleteLoan(loan),
              ),
            ),
        ],
      ),
    );
  }
}
