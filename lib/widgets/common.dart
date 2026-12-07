import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../data/models.dart';

void showToast(String msg, {bool long = false}) {
  Fluttertoast.showToast(msg: msg, toastLength: long ? Toast.LENGTH_LONG : Toast.LENGTH_SHORT);
}

/// Аналог Material3 Card из Compose (скругление 12dp, заливка, elevation).
class AppCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Color? contentColor;
  final double elevation;
  final VoidCallback? onTap;

  const AppCard({super.key, required this.child, this.color, this.contentColor, this.elevation = 1, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = color ?? cs.surfaceContainerHighest;
    final fg = contentColor ?? _onColor(cs, bg);
    return Material(
      color: bg,
      elevation: elevation,
      shadowColor: Colors.black,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IconTheme(
          data: IconThemeData(color: fg),
          child: DefaultTextStyle.merge(style: TextStyle(color: fg), child: child),
        ),
      ),
    );
  }

  static Color _onColor(ColorScheme cs, Color bg) {
    if (bg == cs.primary) return cs.onPrimary;
    if (bg == cs.primaryContainer) return cs.onPrimaryContainer;
    return cs.onSurface;
  }
}

/// Заглушка обложки: drawable/ic_launcher_background.xml (зелёный фон с сеткой).
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final s = size.width > size.height ? size.width / 108 : size.height / 108;
    canvas.translate((size.width - 108 * s) / 2, (size.height - 108 * s) / 2);
    canvas.scale(s);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 108, 108), Paint()..color = const Color(0xFF3DDC84));
    final line = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    for (var v = 9.0; v <= 99; v += 10) {
      canvas.drawLine(Offset(v, 0), Offset(v, 108), line);
      canvas.drawLine(Offset(0, v), Offset(108, v), line);
    }
    for (var v = 29.0; v <= 89; v += 10) {
      canvas.drawLine(Offset(19, v), Offset(89, v), line);
    }
    for (var v = 29.0; v <= 79; v += 10) {
      canvas.drawLine(Offset(v, 19), Offset(v, 89), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class CoverImage extends StatelessWidget {
  final String? path;
  const CoverImage({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    final placeholder = CustomPaint(painter: _GridPainter());
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: placeholder),
        if (path != null)
          Positioned.fill(
            child: Image.file(File(path!), fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder),
          ),
      ],
    );
  }
}

/// Карточка книги (BookItem.kt)
class BookItem extends StatelessWidget {
  final BookEntity book;
  final void Function(BookEntity) onToggleFavorite;
  final void Function(BookEntity) onCycleStatus;
  final void Function(int) onItemClick;

  const BookItem({
    super.key,
    required this.book,
    required this.onToggleFavorite,
    required this.onCycleStatus,
    required this.onItemClick,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final IconData statusIcon;
    final Color statusColor;
    switch (book.status) {
      case ReadingStatus.inProgress:
        statusIcon = Icons.play_circle_filled;
        statusColor = cs.tertiary;
      case ReadingStatus.completed:
        statusIcon = Icons.check_circle;
        statusColor = const Color(0xFF4CAF50);
      case ReadingStatus.notStarted:
        statusIcon = Icons.circle;
        statusColor = cs.onSurface.withOpacity(0.5);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: AppCard(
        elevation: 3,
        onTap: () => onItemClick(book.id),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 100, child: CoverImage(path: book.coverImageUri)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(child: Text(book.name, style: tt.titleMedium)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SmallIconButton(icon: statusIcon, color: statusColor, onTap: () => onCycleStatus(book)),
                              _SmallIconButton(
                                icon: book.isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: book.isFavorite ? cs.primary : cs.onSurface,
                                onTap: () => onToggleFavorite(book),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.label, size: 14, color: cs.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(book.tag.displayName, style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                        ],
                      ),
                      if (book.author.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(book.author, style: tt.bodySmall),
                      ],
                      if (book.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(book.description, style: tt.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _SmallIconButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 24, height: 24),
        iconSize: 24,
        icon: Icon(icon, color: color),
      );
}

/// Центрированный индикатор загрузки.
class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// Верхняя часть, которая прокручивается только если не помещается (чтобы не было overflow).
class FixedHeader extends StatelessWidget {
  final Widget child;
  final double maxFraction;
  const FixedHeader({super.key, required this.child, this.maxFraction = 0.65});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * maxFraction;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: h),
      child: SingleChildScrollView(child: child),
    );
  }
}
