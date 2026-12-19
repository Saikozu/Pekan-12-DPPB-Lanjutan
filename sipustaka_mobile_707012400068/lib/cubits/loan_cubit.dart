import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/loan.dart';
import '../services/api_service.dart';
import 'loan_state.dart';

class LoanCubit extends Cubit<LoanState> {
  final ApiService api;

  LoanCubit(this.api) : super(const LoanState());

  Future<void> loadLoans() async {
    emit(LoanState(loans: state.loans, isLoading: true));
    try {
      final loans = await api.getLoans();
      emit(LoanState(loans: loans));
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, errorText: e.message));
    }
  }

  Future<bool> borrowBook(int bookId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final newLoan = await api.borrowBook(bookId);
      emit(LoanState(
        loans: [newLoan, ...state.loans],
        message: 'Buku berhasil dipinjam 📖',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> returnBook(int loanId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final updated = await api.returnBook(loanId);
      emit(LoanState(
        loans: _replaceLoan(updated),
        message: 'Buku telah dikembalikan ✅',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> deleteLoan(int loanId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      await api.deleteLoan(loanId);
      emit(LoanState(
        loans: state.loans.where((l) => l.id != loanId).toList(),
        message: 'Data peminjaman dihapus 🗑️',
      ));
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  /// Untuk menguji akses GET /api/loans/{id} (termasuk tes 403 Forbidden)
  Future<Loan?> checkLoanById(int loanId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final loan = await api.getLoan(loanId);
      emit(LoanState(
        loans: state.loans,
        message: 'Peminjaman #${loan.id} ditemukan (${loan.status})',
      ));
      return loan;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return null;
    }
  }

  void clearLoans() {
    emit(const LoanState());
  }

  List<Loan> _replaceLoan(Loan newLoan) {
    return state.loans.map((l) => l.id == newLoan.id ? newLoan : l).toList();
  }
}
