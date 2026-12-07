import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../viewmodels/book_view_model.dart';
import '../viewmodels/theme_view_model.dart';
import '../widgets/common.dart';

const List<double> _invert = [
  -1, 0, 0, 0, 255, //
  0, -1, 0, 0, 255,
  0, 0, -1, 0, 255,
  0, 0, 0, 1, 0,
];

class ReaderScreen extends StatefulWidget {
  final int bookId;
  const ReaderScreen({super.key, required this.bookId});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final BookViewModel _vm;
  bool _initialized = false;
  ReaderMode _mode = ReaderMode.pdf;
  double _fontSize = 16;
  int _currentPage = 0;
  bool _horizontal = false;
  double _zoom = 1.0;
  final ScrollController _textScroll = ScrollController();

  PdfController? _pdfController;
  String? _pdfKey;

  @override
  void initState() {
    super.initState();
    _vm = context.read<BookViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _vm.loadBookById(widget.bookId);
    });
  }

  @override
  void dispose() {
    // Сохранение прогресса (DisposableEffect в Kotlin)
    final id = widget.bookId;
    if (_initialized) {
      if (_mode == ReaderMode.pdf) {
        _vm.updateLastReadPage(id, _currentPage);
        _vm.updateHorizontalMode(id, _horizontal);
      } else {
        if (!_horizontal) {
          final off = _textScroll.hasClients ? _textScroll.offset.round() : 0;
          _vm.updateReaderState(id, _mode, off);
        } else {
          _vm.updateLastReadPage(id, _currentPage);
        }
        _vm.updateHorizontalMode(id, _horizontal);
      }
    }
    _pdfController?.dispose();
    _textScroll.dispose();
    super.dispose();
  }

  void _initFrom(BookEntity b) {
    _initialized = true;
    _mode = b.lastReadMode == 'TEXT' ? ReaderMode.text : ReaderMode.pdf;
    _currentPage = b.lastReadPage;
    _horizontal = b.isHorizontal;
    if (_mode == ReaderMode.text) _vm.extractTextFromBook(b);
  }

  void _toggleMode(BookEntity b) {
    setState(() {
      if (_mode == ReaderMode.pdf) {
        _vm.extractTextFromBook(b);
        _mode = ReaderMode.text;
      } else {
        _mode = ReaderMode.pdf;
      }
    });
  }

  void _toggleHorizontal(BookEntity b) {
    final newVal = !_horizontal;
    setState(() => _horizontal = newVal);
    if (_mode == ReaderMode.text) {
      if (newVal) {
        final off = _textScroll.hasClients ? _textScroll.offset.round() : 0;
        _vm.updateReaderState(b.id, _mode, off);
      } else {
        _vm.updateLastReadPage(b.id, _currentPage);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_textScroll.hasClients) {
            _textScroll.jumpTo(b.lastTextScrollOffset.toDouble().clamp(0, _textScroll.position.maxScrollExtent));
          }
        });
      }
    }
  }

  void _ensurePdf(BookEntity b) {
    final key = '${b.id}-${_horizontal ? 'H' : 'V'}';
    if (_pdfKey == key) return;
    _pdfKey = key;
    _pdfController?.dispose();
    _pdfController = PdfController(
      document: PdfDocument.openFile(_vm.getPathForReading(b)),
      initialPage: _currentPage + 1,
    );
  }

  PhotoViewGalleryPageOptions _pageBuilder(BuildContext context, Future<PdfPageImage> pageImage, int index, PdfDocument document) {
    return PhotoViewGalleryPageOptions(
      imageProvider: PdfPageImageProvider(pageImage, index, document.id),
      minScale: PhotoViewComputedScale.contained * 1,
      maxScale: PhotoViewComputedScale.contained * 4,
      initialScale: PhotoViewComputedScale.contained * _zoom,
      heroAttributes: PhotoViewHeroAttributes(tag: '${document.id}-$index'),
    );
  }

  Widget _pdfView(BookEntity b, bool isDark) {
    _ensurePdf(b);
    final view = PdfView(
      key: ValueKey('${_pdfKey!}-$_zoom'),
      controller: _pdfController!,
      scrollDirection: _horizontal ? Axis.horizontal : Axis.vertical,
      pageSnapping: _horizontal,
      onPageChanged: (page) => _currentPage = page - 1,
      builders: PdfViewBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) => const Loading(),
        pageLoaderBuilder: (_) => const Loading(),
        errorBuilder: (_, error) => Center(child: Text('Ошибка загрузки PDF: $error')),
        pageBuilder: _pageBuilder,
      ),
    );
    if (!isDark) return view;
    return ColorFiltered(colorFilter: const ColorFilter.matrix(_invert), child: view);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    final theme = context.watch<ThemeViewModel>();
    final isDark = theme.isDarkTheme;
    final book = vm.selectedBook;

    if (book == null || book.id != widget.bookId) {
      return const Scaffold(body: Loading());
    }
    if (!_initialized) _initFrom(book);

    final Widget content;
    if (_mode == ReaderMode.pdf) {
      content = _pdfView(book, isDark);
    } else {
      final text = vm.extractedText;
      if (text == null) {
        content = const Loading();
      } else if (_horizontal) {
        content = PaginatedTextReader(
          text: text,
          fontSize: _fontSize,
          currentPage: _currentPage,
          onPageChange: (p) => _currentPage = p,
        );
      } else {
        content = _TextReaderView(
          text: text,
          fontSize: _fontSize,
          controller: _textScroll,
          initialOffset: book.lastTextScrollOffset.toDouble(),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(book.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Сменить режим чтения',
            onPressed: () => _toggleMode(book),
            icon: Icon(_mode == ReaderMode.pdf ? Icons.text_fields : Icons.picture_as_pdf),
          ),
          if (_mode == ReaderMode.pdf) ...[
            IconButton(
              onPressed: () => setState(() => _zoom = (_zoom - 0.5).clamp(1.0, 4.0)),
              icon: const Icon(Icons.zoom_out),
            ),
            IconButton(
              onPressed: () => setState(() => _zoom = (_zoom + 0.5).clamp(1.0, 4.0)),
              icon: const Icon(Icons.zoom_in),
            ),
          ] else ...[
            IconButton(onPressed: () => setState(() => _fontSize *= 0.9), icon: const Icon(Icons.text_decrease)),
            IconButton(onPressed: () => setState(() => _fontSize *= 1.1), icon: const Icon(Icons.text_increase)),
          ],
          IconButton(
            tooltip: 'Сменить режим прокрутки',
            onPressed: () => _toggleHorizontal(book),
            icon: Icon(_horizontal ? Icons.swap_vert : Icons.swap_horiz),
          ),
          IconButton(
            tooltip: 'Сменить тему',
            onPressed: () => theme.toggleTheme(!isDark),
            icon: Icon(isDark ? Icons.wb_sunny : Icons.dark_mode),
          ),
        ],
      ),
      body: content,
    );
  }
}

class _TextReaderView extends StatefulWidget {
  final String text;
  final double fontSize;
  final ScrollController controller;
  final double initialOffset;
  const _TextReaderView({required this.text, required this.fontSize, required this.controller, required this.initialOffset});
  @override
  State<_TextReaderView> createState() => _TextReaderViewState();
}

class _TextReaderViewState extends State<_TextReaderView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = widget.controller;
      if (c.hasClients) c.jumpTo(widget.initialOffset.clamp(0, c.position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: SingleChildScrollView(
        controller: widget.controller,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: Text(widget.text,
              style: TextStyle(
                  fontSize: widget.fontSize, height: 1.5, color: Theme.of(context).colorScheme.onSurface)),
        ),
      ),
    );
  }
}

/// Постраничное чтение текста (PaginatedTextReader).
class PaginatedTextReader extends StatefulWidget {
  final String text;
  final double fontSize;
  final int currentPage;
  final ValueChanged<int> onPageChange;
  const PaginatedTextReader({
    super.key,
    required this.text,
    required this.fontSize,
    required this.currentPage,
    required this.onPageChange,
  });
  @override
  State<PaginatedTextReader> createState() => _PaginatedTextReaderState();
}

class _PaginatedTextReaderState extends State<PaginatedTextReader> {
  List<String> _pages = const [];
  Size? _size;
  double? _fs;
  int _gen = 0;
  PageController? _pc;

  @override
  void dispose() {
    _pc?.dispose();
    super.dispose();
  }

  Future<void> _paginate(Size size, double fs, TextStyle base) async {
    final gen = ++_gen;
    final style = base.copyWith(fontSize: fs, height: 1.5);
    final width = size.width - 32;
    final maxH = size.height - 32;
    final words = widget.text.split(' ');
    final tp = TextPainter(textDirection: TextDirection.ltr);

    bool fits(int start, int count) {
      tp.text = TextSpan(text: words.sublist(start, start + count).join(' '), style: style);
      tp.layout(maxWidth: width);
      return tp.height <= maxH;
    }

    final pages = <String>[];
    var start = 0;
    var guess = 200;
    while (start < words.length) {
      final remaining = words.length - start;
      var k = guess.clamp(1, remaining);
      if (fits(start, k)) {
        var step = 1;
        while (k < remaining && fits(start, (k + step).clamp(1, remaining))) {
          k = (k + step).clamp(1, remaining);
          step *= 2;
        }
        if (k < remaining) {
          var lo = k, hi = (k + step).clamp(1, remaining);
          while (hi - lo > 1) {
            final mid = (lo + hi) ~/ 2;
            if (fits(start, mid)) {
              lo = mid;
            } else {
              hi = mid;
            }
          }
          k = lo;
        }
      } else {
        var hi = k, lo = 0;
        while (hi - lo > 1) {
          final mid = (lo + hi) ~/ 2;
          if (fits(start, mid)) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        k = lo < 1 ? 1 : lo;
      }
      pages.add(words.sublist(start, start + k).join(' '));
      start += k;
      guess = k;
      if (pages.length % 8 == 0) {
        await Future<void>.delayed(Duration.zero);
        if (gen != _gen || !mounted) return;
      }
    }
    tp.dispose();
    if (gen != _gen || !mounted) return;
    final old = _pc;
    final initial = widget.currentPage.clamp(0, pages.isEmpty ? 0 : pages.length - 1);
    setState(() {
      _pages = pages;
      _pc = PageController(initialPage: initial);
    });
    old?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final color = Theme.of(context).colorScheme.onSurface;
    return LayoutBuilder(builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      if (_size != size || _fs != widget.fontSize) {
        _size = size;
        _fs = widget.fontSize;
        _pages = const [];
        WidgetsBinding.instance.addPostFrameCallback((_) => _paginate(size, widget.fontSize, base));
      }
      if (_pages.isEmpty || _pc == null) return const Loading();
      return PageView.builder(
        controller: _pc,
        itemCount: _pages.length,
        onPageChanged: widget.onPageChange,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.all(16),
          child: SelectionArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Text(_pages[i], style: TextStyle(fontSize: widget.fontSize, height: 1.5, color: color)),
            ),
          ),
        ),
      );
    });
  }
}
