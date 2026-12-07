import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/book_view_model.dart';
import '../widgets/common.dart';

void openDetail(BuildContext context, int id) => Navigator.of(context).pushNamed('/book_detail', arguments: id);

/// Каталог (HomeScreen)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Каталог книг')),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: vm.books.length,
        itemBuilder: (_, i) => BookItem(
          book: vm.books[i],
          onToggleFavorite: vm.toggleFavorite,
          onCycleStatus: vm.cycleReadingStatus,
          onItemClick: (id) => openDetail(context, id),
        ),
      ),
    );
  }
}

/// Избранное (FavoritesScreen)
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    final fav = vm.books.where((b) => b.isFavorite).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Избранные книги')),
      body: fav.isEmpty
          ? const Center(child: Text('Пока нет избранных книг'))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: fav.length,
              itemBuilder: (_, i) => BookItem(
                book: fav[i],
                onToggleFavorite: vm.toggleFavorite,
                onCycleStatus: vm.cycleReadingStatus,
                onItemClick: (id) => openDetail(context, id),
              ),
            ),
    );
  }
}
