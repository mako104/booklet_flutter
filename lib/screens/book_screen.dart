import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../viewmodels/book_view_model.dart';
import '../widgets/common.dart';
import 'catalog_screens.dart';

/// «Моя библиотека» — добавление / редактирование / удаление книг (BookScreen)
class BookScreen extends StatefulWidget {
  const BookScreen({super.key});
  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  final _name = TextEditingController();
  final _author = TextEditingController();
  final _description = TextEditingController();
  String? _pdfPath;
  String? _coverPath;
  BookTag _tag = BookTag.hobby;
  BookEntity? _editing;

  @override
  void dispose() {
    _name.dispose();
    _author.dispose();
    _description.dispose();
    super.dispose();
  }

  void _clear() {
    setState(() {
      _editing = null;
      _name.clear();
      _author.clear();
      _description.clear();
      _pdfPath = null;
      _coverPath = null;
      _tag = BookTag.hobby;
    });
  }

  Future<void> _pickPdf() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    final p = r?.files.single.path;
    if (p != null) setState(() => _pdfPath = p);
  }

  Future<void> _pickCover() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    final p = r?.files.single.path;
    if (p != null) setState(() => _coverPath = p);
  }

  void _submit(BookViewModel vm) {
    final editing = _editing;
    if (editing != null) {
      vm.updateBook(editing.copyWith(name: _name.text, author: _author.text, description: _description.text, tag: _tag));
    } else {
      final pdf = _pdfPath;
      if (_name.text.trim().isNotEmpty && pdf != null) {
        vm.addBook(
          name: _name.text,
          author: _author.text,
          description: _description.text,
          filePath: pdf,
          coverPath: _coverPath,
          tag: _tag,
        );
      }
    }
    _clear();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    final tt = Theme.of(context).textTheme;
    final books = vm.books;

    return Scaffold(
      appBar: AppBar(title: const Text('Моя библиотека')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FixedHeader(
              maxFraction: 0.62,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Название книги', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _author,
                    decoration: const InputDecoration(labelText: 'Автор книги', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _description,
                    decoration: const InputDecoration(labelText: 'Описание', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Text('Тег книги:', style: tt.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final tag in BookTag.values)
                        FilterChip(
                          showCheckmark: false,
                          selected: _tag == tag,
                          onSelected: (_) => setState(() => _tag = tag),
                          label: Text(tag.displayName),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _pickPdf,
                          child: Text(_pdfPath != null ? 'PDF выбран' : 'Выбрать PDF'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: _pickCover,
                          child: Text(_coverPath != null ? 'Обложка выбрана' : 'Выбрать обложку'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _submit(vm),
                      child: Text(_editing != null ? 'Сохранить изменения' : 'Добавить книгу'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Список книг:', style: tt.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: books.isEmpty
                  ? const Center(child: Text('Нет книг. Добавьте первую книгу.'))
                  : ListView.separated(
                      itemCount: books.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final book = books[i];
                        return Column(
                          children: [
                            BookItem(
                              book: book,
                              onToggleFavorite: vm.toggleFavorite,
                              onCycleStatus: vm.cycleReadingStatus,
                              onItemClick: (id) => openDetail(context, id),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: 'Редактировать',
                                  icon: const Icon(Icons.create),
                                  onPressed: () => setState(() {
                                    _editing = book;
                                    _name.text = book.name;
                                    _author.text = book.author;
                                    _description.text = book.description;
                                    _tag = book.tag;
                                    _pdfPath = null;
                                    _coverPath = null;
                                  }),
                                ),
                                IconButton(
                                  tooltip: 'Удалить',
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => vm.deleteBook(book),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
