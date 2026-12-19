import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../models/book.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/gradient_button.dart';

class BookFormPage extends StatefulWidget {
  final Book? book;

  const BookFormPage({super.key, this.book});

  @override
  State<BookFormPage> createState() => _BookFormPageState();
}

class _BookFormPageState extends State<BookFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _penulisController;
  late final TextEditingController _penerbitController;
  late final TextEditingController _tahunController;
  late final TextEditingController _stokController;

  UploadFile? _newCover;
  bool _removeOldCover = false;

  bool get isEdit => widget.book != null;
  bool get _showOldCover =>
      isEdit && widget.book!.hasCover && !_removeOldCover && _newCover == null;

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(text: widget.book?.judul ?? '');
    _penulisController =
        TextEditingController(text: widget.book?.penulis ?? '');
    _penerbitController =
        TextEditingController(text: widget.book?.penerbit ?? '');
    _tahunController = TextEditingController(
      text: widget.book != null ? '${widget.book!.tahunTerbit}' : '',
    );
    _stokController = TextEditingController(
      text: widget.book != null ? '${widget.book!.stok}' : '',
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _penulisController.dispose();
    _penerbitController.dispose();
    _tahunController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  /// Pilih file sampul (jpg, jpeg, png, maksimal 2 MB).
  /// FileType.any dipakai agar saat pengujian format salah (misal PDF/TXT),
  /// file dapat dipilih dan ditolak oleh validasi 422 server Laravel.
  Future<void> _pickCover() async {
    final picked = await FilePicker.pickFile(type: FileType.any);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.length > maxCoverSize) {
      showMessage('Ukuran sampul maksimal 2 MB', isError: true);
      return;
    }

    setState(() {
      _newCover = UploadFile(name: picked.name, bytes: bytes);
    });
  }

  Future<void> _save() async {
    final bookCubit = context.read<BookCubit>();
    final judul = _judulController.text.trim();
    final penulis = _penulisController.text.trim();
    final penerbit = _penerbitController.text.trim();
    final tahun = _tahunController.text.trim();
    final stok = _stokController.text.trim();

    final bool success;
    if (isEdit) {
      success = await bookCubit.updateBook(
        id: widget.book!.id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahun,
        stok: stok,
        cover: _newCover,
        removeCover: _removeOldCover && _newCover == null,
      );
    } else {
      success = await bookCubit.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahun,
        stok: stok,
        cover: _newCover,
      );
    }

    if (success && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Buku' : 'Tambah Buku Baru'),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.mainGradient),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    AppTextField(
                      controller: _judulController,
                      label: 'Judul Buku',
                      icon: Icons.title_rounded,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _penulisController,
                      label: 'Penulis',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _penerbitController,
                      label: 'Penerbit',
                      icon: Icons.business_rounded,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _tahunController,
                            label: 'Tahun Terbit',
                            icon: Icons.date_range_rounded,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            controller: _stokController,
                            label: 'Stok',
                            icon: Icons.inventory_2_outlined,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildCoverCard(),
              const SizedBox(height: 24),
              BlocBuilder<BookCubit, BookState>(
                builder: (context, state) {
                  return GradientButton(
                    text: isEdit ? 'Simpan Perubahan' : 'Simpan Buku',
                    icon: isEdit ? Icons.save_rounded : Icons.add_rounded,
                    isLoading: state.isSaving,
                    onPressed: _save,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverCard() {
    final hasFile = _newCover != null || _showOldCover;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.image_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Sampul Buku (opsional)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_newCover != null) ...[
            if (isImageCover(_newCover!.name))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    _newCover!.bytes,
                    height: 180,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ListTile(
              tileColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(
                isImageCover(_newCover!.name)
                    ? Icons.image_rounded
                    : Icons.warning_amber_rounded,
                color: isImageCover(_newCover!.name)
                    ? AppColors.primary
                    : AppColors.danger,
              ),
              title: Text(_newCover!.name, overflow: TextOverflow.ellipsis),
              subtitle: Text('${_newCover!.sizeText} • file baru'),
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                onPressed: () => setState(() => _newCover = null),
              ),
            ),
          ] else if (_showOldCover) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                widget.book!.coverImageUrl,
                height: 160,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              tileColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: const Icon(Icons.image_rounded, color: AppColors.primary),
              title: Text(widget.book!.coverName ?? 'Sampul saat ini'),
              subtitle: const Text('Sampul tersimpan di server'),
              trailing: IconButton(
                tooltip: 'Hapus sampul',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                onPressed: () => setState(() => _removeOldCover = true),
              ),
            ),
          ],
          if (hasFile) const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickCover,
            icon: Icon(
              hasFile
                  ? Icons.swap_horiz_rounded
                  : Icons.cloud_upload_outlined,
            ),
            label: Text(hasFile ? 'Ganti Sampul' : 'Pilih Sampul'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.5),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Format JPG, JPEG, atau PNG • maks. 2 MB',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}
