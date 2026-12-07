import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../viewmodels/book_view_model.dart';
import '../widgets/common.dart';

class BookDetailScreen extends StatefulWidget {
  final int bookId;
  const BookDetailScreen({super.key, required this.bookId});
  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this)..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BookViewModel>().loadBookById(widget.bookId);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    final cs = Theme.of(context).colorScheme;
    final book = vm.selectedBook;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(book?.name ?? 'Загрузка...', maxLines: 1, overflow: TextOverflow.ellipsis),
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      bottomNavigationBar: (book != null && book.fileUri.isNotEmpty)
          ? Container(
              height: 80,
              color: cs.surfaceContainer,
              alignment: Alignment.center,
              child: SafeArea(
                top: false,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pushNamed('/reader', arguments: book.id),
                  child: const Text('Читать'),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            labelColor: cs.primary,
            unselectedLabelColor: cs.onSurfaceVariant,
            indicatorColor: cs.primary,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: cs.outlineVariant,
            tabs: const [Tab(text: 'Детали'), Tab(text: 'Заметки'), Tab(text: 'Теги')],
          ),
          Expanded(
            child: switch (_tabs.index) {
              0 => _BookInfo(book: book, pageCount: vm.pageCount),
              1 => _NotesTab(book: book, vm: vm),
              _ => _TagsTab(book: book, vm: vm),
            },
          ),
        ],
      ),
    );
  }
}

class _BookInfo extends StatelessWidget {
  final BookEntity? book;
  final int pageCount;
  const _BookInfo({required this.book, required this.pageCount});

  @override
  Widget build(BuildContext context) {
    final b = book;
    if (b == null) return const Loading();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            FractionallySizedBox(
              widthFactor: 0.6,
              child: SizedBox(
                height: 250,
                child: AppCard(elevation: 4, child: CoverImage(path: b.coverImageUri)),
              ),
            ),
            const SizedBox(height: 16),
            if (b.author.trim().isNotEmpty) ...[
              Text(b.author, style: tt.titleMedium?.copyWith(color: cs.onSurfaceVariant)),
              const SizedBox(height: 8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Row(
                  children: [
                    Icon(b.status.icon, color: cs.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(b.status.displayName, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
                Text(pageCount > 0 ? 'Страниц: $pageCount' : 'Подсчет страниц...', style: tt.bodyMedium),
              ],
            ),
            const SizedBox(height: 16),
            if (b.description.trim().isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Описание:', style: tt.titleSmall),
                    const SizedBox(height: 4),
                    Text(b.description, style: tt.bodyMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotesTab extends StatefulWidget {
  final BookEntity? book;
  final BookViewModel vm;
  const _NotesTab({required this.book, required this.vm});
  @override
  State<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<_NotesTab> {
  final TextEditingController _c = TextEditingController();
  bool _editing = false;
  String _original = '';

  @override
  void initState() {
    super.initState();
    _original = widget.book?.notes ?? '';
    _c.text = _original;
    _c.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(covariant _NotesTab old) {
    super.didUpdateWidget(old);
    final n = widget.book?.notes ?? '';
    if (n != (old.book?.notes ?? '')) {
      _c.text = n;
      _original = n;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _changed => _c.text.trim() != _original.trim();

  void _cancel() => setState(() {
        _c.text = _original;
        _editing = false;
      });

  void _save(BookEntity b) {
    widget.vm.updateNotes(b.id, _c.text);
    setState(() => _editing = false);
  }

  void _addTemplate(String template) {
    _c.text = _c.text.trim().isEmpty ? template : '${_c.text}\n\n$template';
    _c.selection = TextSelection.collapsed(offset: _c.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    if (b == null) return const Loading();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final notes = b.notes;
    final now = DateTime.now();
    final dtFull = DateFormat('dd.MM.yyyy HH:mm').format(now);
    final dt = DateFormat('dd.MM.yyyy').format(now);

    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Заметки', style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (notes.trim().isNotEmpty)
              Text('${notes.length} символов', style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
        Row(
          children: [
            if (_editing) ...[
              IconButton(onPressed: _cancel, icon: Icon(Icons.close, color: cs.error), tooltip: 'Отмена'),
              IconButton(
                onPressed: _changed ? () => _save(b) : null,
                tooltip: 'Сохранить',
                icon: Icon(Icons.save, color: _changed ? cs.primary : cs.onSurface.withOpacity(0.38)),
              ),
            ] else ...[
              IconButton(onPressed: () => setState(() => _editing = true), icon: const Icon(Icons.edit), tooltip: 'Редактировать'),
              if (notes.trim().isNotEmpty)
                IconButton(
                  onPressed: () => widget.vm.updateNotes(b.id, ''),
                  icon: Icon(Icons.delete, color: cs.error),
                  tooltip: 'Удалить все заметки',
                ),
            ],
          ],
        ),
      ],
    );

    Widget body;
    if (_editing) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Быстрые шаблоны:', style: tt.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('📝 Заметка'),
                onPressed: () => _addTemplate('Простая заметка: $dtFull\n\nТекст вашей заметки...'),
              ),
              ActionChip(
                label: const Text('📖 Цитата'),
                onPressed: () => _addTemplate('Цитата от $dt\n"Ваша цитата здесь..."\n\nКомментарий к цитате...'),
              ),
              ActionChip(
                label: const Text('💡 Идея'),
                onPressed: () => _addTemplate('💡 Идея: $dt\n\nОписание идеи...'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 300,
            child: TextField(
              controller: _c,
              expands: true,
              minLines: null,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                labelText: 'Ваши заметки',
                hintText: 'Начните писать или используйте шаблоны выше...',
                border: const OutlineInputBorder(),
                helperText: '${_c.text.length} символов',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: _cancel, child: const Text('Отмена'))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _changed ? () => _save(b) : null,
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.save, size: 18),
                    SizedBox(width: 8),
                    Text('Сохранить'),
                  ]),
                ),
              ),
            ],
          ),
        ],
      );
    } else if (notes.trim().isNotEmpty) {
      body = SizedBox(
        width: double.infinity,
        child: AppCard(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Ваши заметки', style: tt.titleLarge),
                    Text('${notes.length} симв.', style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: Text(notes, style: tt.bodyLarge)),
                const SizedBox(height: 24),
                Center(
                  child: SizedBox(
                    width: 200,
                    child: OutlinedButton(
                      onPressed: () => setState(() => _editing = true),
                      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Редактировать'),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      body = Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.note_add, size: 80, color: cs.onSurfaceVariant.withOpacity(0.6)),
            const SizedBox(height: 24),
            Text('Заметок пока нет', style: tt.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text('Добавьте свои мысли, цитаты и идеи по этой книге',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant), textAlign: TextAlign.center),
            const SizedBox(height: 32),
            SizedBox(
              width: 200,
              child: FilledButton(
                onPressed: () => setState(() => _editing = true),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add, size: 18),
                  SizedBox(width: 8),
                  Flexible(child: Text('Добавить заметки', overflow: TextOverflow.ellipsis)),
                ]),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 16),
          if (!_editing && notes.trim().isEmpty) Center(child: body) else body,
        ],
      ),
    );
  }
}

class _TagsTab extends StatelessWidget {
  final BookEntity? book;
  final BookViewModel vm;
  const _TagsTab({required this.book, required this.vm});

  @override
  Widget build(BuildContext context) {
    final b = book;
    if (b == null) return const Loading();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Тег книги', style: tt.headlineSmall),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: AppCard(
              color: cs.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.label, size: 24),
                    const SizedBox(width: 16),
                    Text(b.tag.displayName, style: tt.titleMedium?.copyWith(color: cs.onPrimaryContainer)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text('Выберите новый тег:', style: tt.titleMedium),
          const SizedBox(height: 16),
          for (final tag in BookTag.values) ...[
            SizedBox(
              width: double.infinity,
              child: AppCard(
                color: b.tag == tag ? cs.primary : cs.surface,
                onTap: () => vm.updateBookTag(b.id, tag),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.label, size: 24),
                      const SizedBox(width: 16),
                      Text(tag.displayName, style: tt.bodyLarge?.copyWith(color: b.tag == tag ? cs.onPrimary : cs.onSurface)),
                    ],
                  ),
                ),
              ),
            ),
            if (tag != BookTag.values.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
