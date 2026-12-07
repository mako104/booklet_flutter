import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/user_repositories.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/book_detail_screen.dart';
import 'screens/main_shell.dart';
import 'screens/profile_screens.dart';
import 'screens/reader_screen.dart';
import 'theme/app_theme.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/book_view_model.dart';
import 'viewmodels/theme_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  runApp(BookletApp(prefs: prefs));
}

class BookletApp extends StatelessWidget {
  final SharedPreferences prefs;
  const BookletApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeViewModel(prefs)),
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(
            auth: FirebaseAuth.instance,
            firestoreRepository: UserRepositoryFirebase(),
            localRepository: UserRepository(),
          ),
        ),
        ChangeNotifierProvider(create: (_) => BookViewModel()),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, theme, _) {
          final dark = theme.isDarkTheme;
          return MaterialApp(
            title: 'Booklet',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(false),
            darkTheme: buildTheme(true),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            initialRoute: FirebaseAuth.instance.currentUser == null ? '/login' : '/home',
            onGenerateRoute: (settings) {
              Widget page;
              switch (settings.name) {
                case '/login':
                  page = const LoginScreen();
                case '/register':
                  page = const RegisterScreen();
                case '/home':
                  page = const MainShell();
                case '/edit_profile':
                  page = const EditProfileRoute();
                case '/book_detail':
                  page = BookDetailScreen(bookId: settings.arguments as int);
                case '/reader':
                  page = ReaderScreen(bookId: settings.arguments as int);
                default:
                  page = const LoginScreen();
              }
              return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
            },
          );
        },
      ),
    );
  }
}
