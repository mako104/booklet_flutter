import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../viewmodels/book_view_model.dart';
import '../widgets/common.dart';
import 'catalog_screens.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final books = vm.filteredBooks;
    if (_c.text != vm.searchQuery) {
      _c.value = TextEditingValue(text: vm.searchQuery, selection: TextSelection.collapsed(offset: vm.searchQuery.length));
    }
    final hasFilters = vm.selectedTag != null || vm.selectedStatus != null || vm.searchQuery.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Поиск и фильтры'),
        actions: [
          IconButton(onPressed: vm.clearFilters, icon: const Icon(Icons.clear_all), tooltip: 'Очистить фильтры'),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FixedHeader(
              maxFraction: 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _c,
                    onChanged: vm.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: 'Поиск по названию или автору',
                      hintText: 'Введите название книги...',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: vm.searchQuery.trim().isNotEmpty
                          ? IconButton(onPressed: () => vm.setSearchQuery(''), icon: const Icon(Icons.close))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Теги:', style: tt.titleSmall),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final tag in BookTag.values)
                        FilterChip(
                          showCheckmark: false,
                          selected: vm.selectedTag == tag,
                          onSelected: (_) => vm.setSelectedTag(vm.selectedTag == tag ? null : tag),
                          label: Text(tag.displayName),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Статус чтения:', style: tt.titleSmall),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final st in ReadingStatus.values)
                        FilterChip(
                          showCheckmark: false,
                          selected: vm.selectedStatus == st,
                          onSelected: (_) => vm.setSelectedStatus(vm.selectedStatus == st ? null : st),
                          avatar: Icon(st.icon, size: 16),
                          label: Text(st.displayName),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Сортировка:', style: tt.titleSmall),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        showCheckmark: false,
                        selected: vm.sortOrder == SortOrder.asc,
                        onSelected: (_) => vm.setSortOrder(SortOrder.asc),
                        avatar: const Icon(Icons.sort_by_alpha, size: 16),
                        label: const Text('А → Я'),
                      ),
                      FilterChip(
                        showCheckmark: false,
                        selected: vm.sortOrder == SortOrder.desc,
                        onSelected: (_) => vm.setSortOrder(SortOrder.desc),
                        avatar: const Icon(Icons.sort_by_alpha, size: 16),
                        label: const Text('Я → А'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Найдено книг: ${books.length}', style: tt.titleMedium),
                      if (hasFilters)
                        ActionChip(
                          onPressed: vm.clearFilters,
                          avatar: const Icon(Icons.clear, size: 16),
                          label: const Text('Сбросить фильтры'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: books.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off, size: 64),
                          const SizedBox(height: 16),
                          const Text('Книги не найдены'),
                          Text('Попробуйте изменить параметры поиска', style: tt.bodySmall?.copyWith(color: cs.onSurface)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: books.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => BookItem(
                        book: books[i],
                        onToggleFavorite: vm.toggleFavorite,
                        onCycleStatus: vm.cycleReadingStatus,
                        onItemClick: (id) => openDetail(context, id),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
