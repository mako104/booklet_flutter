import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/user_repositories.dart';
import '../viewmodels/profile_view_model.dart';
import 'book_screen.dart';
import 'catalog_screens.dart';
import 'profile_screens.dart';
import 'search_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Нижняя навигация (NavigationBar из MainActivity.kt) + 5 вкладок.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final List<int> _history = [0];

  void _select(int i) {
    setState(() {
      if (i == 0) {
        _history
          ..clear()
          ..add(0);
      } else {
        _history.add(i);
      }
      _index = i;
    });
  }

  Widget _page() {
    switch (_index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const FavoritesScreen();
      case 2:
        return const SearchScreen();
      case 3:
        return const BookScreen();
      default:
        return ChangeNotifierProvider(
          create: (_) => ProfileViewModel(
            firestoreRepository: UserRepositoryFirebase(),
            userRepository: UserRepository(),
            auth: FirebaseAuth.instance,
          ),
          child: const ProfileScreen(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _history.length <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _history.removeLast();
            _index = _history.last;
          });
        }
      },
      child: Scaffold(
        body: KeyedSubtree(key: ValueKey(_index), child: _page()),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Каталог'),
            NavigationDestination(icon: Icon(Icons.favorite), label: 'Моё'),
            NavigationDestination(icon: Icon(Icons.search), label: 'Поиск'),
            NavigationDestination(icon: Icon(Icons.book), label: 'Книги'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Профиль'),
          ],
        ),
      ),
    );
  }
}
