import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../data/book_repository.dart';
import '../data/models.dart';

enum SortOrder { asc, desc }

String _extractTextIsolate(String path) {
  final bytes = File(path).readAsBytesSync();
  final doc = sf.PdfDocument(inputBytes: bytes);
  final extractor = sf.PdfTextExtractor(doc);
  final sb = StringBuffer();
  for (var i = 0; i < doc.pages.count; i++) {
    sb.write(extractor.extractText(startPageIndex: i, endPageIndex: i));
    sb.write('\n\n');
  }
  doc.dispose();
  return sb.toString();
}

class BookViewModel extends ChangeNotifier {
  final BookRepository _repo = BookRepository();
  bool _disposed = false;

  List<BookEntity> books = [];
  BookEntity? selectedBook;
  int pageCount = 0;
  String? extractedText;
  int? _extractedForBookId;

  String searchQuery = '';
  BookTag? selectedTag;
  ReadingStatus? selectedStatus;
  SortOrder sortOrder = SortOrder.asc;

  BookViewModel() {
    reload();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> reload() async {
    books = await _repo.getAll();
    _notify();
  }

  List<BookEntity> get filteredBooks {
    var result = books;
    final q = searchQuery;
    if (q.trim().isNotEmpty) {
      final l = q.toLowerCase();
      result = result
          .where((b) =>
              b.name.toLowerCase().contains(l) ||
              b.author.toLowerCase().contains(l) ||
              b.description.toLowerCase().contains(l))
          .toList();
    }
    if (selectedTag != null) result = result.where((b) => b.tag == selectedTag).toList();
    if (selectedStatus != null) result = result.where((b) => b.status == selectedStatus).toList();
    final sorted = [...result];
    sorted.sort((a, b) => sortOrder == SortOrder.asc ? a.name.compareTo(b.name) : b.name.compareTo(a.name));
    return sorted;
  }

  void setSearchQuery(String q) {
    searchQuery = q;
    _notify();
  }

  void setSelectedTag(BookTag? t) {
    selectedTag = t;
    _notify();
  }

  void setSelectedStatus(ReadingStatus? s) {
    selectedStatus = s;
    _notify();
  }

  void setSortOrder(SortOrder o) {
    sortOrder = o;
    _notify();
  }

  void clearFilters() {
    searchQuery = '';
    selectedTag = null;
    selectedStatus = null;
    sortOrder = SortOrder.asc;
    _notify();
  }

  Future<void> _afterChange(BookEntity updated) async {
    await _repo.updateBook(updated);
    if (selectedBook?.id == updated.id) selectedBook = updated;
    await reload();
  }

  Future<void> updateNotes(int bookId, String notes) async {
    try {
      await _repo.updateNotes(bookId, notes);
      if (selectedBook?.id == bookId) selectedBook = selectedBook!.copyWith(notes: notes);
      _notify();
      await loadBookById(bookId, resetFirst: false);
      await reload();
    } catch (e) {
      debugPrint('BookViewModel: ошибка при обновлении заметок: $e');
    }
  }

  Future<void> updateBookTag(int bookId, BookTag tag) async {
    final book = await _repo.getBookById(bookId);
    if (book == null) return;
    await _repo.updateBook(book.copyWith(tag: tag));
    selectedBook = await _repo.getBookById(bookId);
    await reload();
  }

  Future<void> addBook({
    required String name,
    required String author,
    required String description,
    required String filePath,
    String? coverPath,
    BookTag tag = BookTag.hobby,
  }) async {
    final internalFile = await _copyToInternal(filePath, 'book_${DateTime.now().millisecondsSinceEpoch}.pdf');
    if (internalFile == null) return;
    String? internalCover;
    if (coverPath != null) {
      final f = await _copyToInternal(coverPath, 'cover_${DateTime.now().millisecondsSinceEpoch}.jpg');
      internalCover = f?.path;
    }
    await _repo.insert(BookEntity(
      name: name,
      author: author,
      description: description,
      fileUri: filePath,
      internalPath: internalFile.path,
      coverImageUri: internalCover,
      tag: tag,
    ));
    await reload();
  }

  Future<File?> _copyToInternal(String srcPath, String newName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      return await File(srcPath).copy('${dir.path}/$newName');
    } catch (e) {
      debugPrint('copy error: $e');
      return null;
    }
  }

  Future<void> loadBookById(int id, {bool resetFirst = true}) async {
    if (resetFirst) {
      selectedBook = null;
      pageCount = 0;
      _notify();
    }
    final book = await _repo.getBookById(id);
    selectedBook = book;
    _notify();
    if (book != null) await _loadPdfPageCount(book);
  }

  /// Путь для чтения (внутренняя копия, иначе исходный файл).
  String getPathForReading(BookEntity book) {
    final p = book.internalPath;
    if (p != null && File(p).existsSync()) return p;
    return book.fileUri;
  }

  Future<void> updateBook(BookEntity book) async {
    await _afterChange(book);
  }

  Future<void> deleteBook(BookEntity book) async {
    try {
      if (book.internalPath != null) await File(book.internalPath!).delete();
    } catch (_) {}
    try {
      if (book.coverImageUri != null) await File(book.coverImageUri!).delete();
    } catch (_) {}
    await _repo.delete(book);
    await reload();
  }

  Future<void> toggleFavorite(BookEntity book) => _afterChange(book.copyWith(isFavorite: !book.isFavorite));

  Future<void> cycleReadingStatus(BookEntity book) {
    final next = switch (book.status) {
      ReadingStatus.notStarted => ReadingStatus.inProgress,
      ReadingStatus.inProgress => ReadingStatus.completed,
      ReadingStatus.completed => ReadingStatus.notStarted,
    };
    return _afterChange(book.copyWith(status: next));
  }

  Future<void> _loadPdfPageCount(BookEntity book) async {
    try {
      final doc = await pdfx.PdfDocument.openFile(getPathForReading(book));
      pageCount = doc.pagesCount;
      await doc.close();
    } catch (e) {
      pageCount = 0;
    }
    _notify();
  }

  Future<void> updateLastReadPage(int bookId, int page) async {
    final book = await _repo.getBookById(bookId);
    if (book != null && book.lastReadPage != page) {
      final updated = book.copyWith(lastReadPage: page);
      await _repo.updateBook(updated);
      if (selectedBook?.id == bookId) selectedBook = updated;
      _notify();
    }
  }

  Future<void> extractTextFromBook(BookEntity book) async {
    if (extractedText != null && _extractedForBookId == book.id) return;
    extractedText = null;
    _extractedForBookId = null;
    _notify();
    try {
      final text = await compute(_extractTextIsolate, getPathForReading(book));
      extractedText = text;
      _extractedForBookId = book.id;
    } catch (e) {
      debugPrint('Ошибка при извлечении текста из PDF: $e');
      extractedText = 'Ошибка при извлечении текста из книги.';
      _extractedForBookId = book.id;
    }
    _notify();
  }

  Future<void> updateReaderState(int bookId, ReaderMode mode, int scrollOffset) async {
    await _repo.updateReaderState(bookId, mode == ReaderMode.pdf ? 'PDF' : 'TEXT', scrollOffset);
  }

  Future<void> updateHorizontalMode(int bookId, bool isHorizontal) async {
    final book = await _repo.getBookById(bookId);
    if (book != null && book.isHorizontal != isHorizontal) {
      await _repo.updateBook(book.copyWith(isHorizontal: isHorizontal));
    }
  }

  int getBooksCountByTag(BookTag tag) => books.where((b) => b.tag == tag).length;
  int getBooksCountByStatus(ReadingStatus s) => books.where((b) => b.status == s).length;
}
