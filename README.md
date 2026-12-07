# Booklet (Flutter)

Перенос Android-приложения Booklet (Kotlin + Jetpack Compose + Room + Firebase) на Flutter.
Firebase-проект тот же (`compot-8daee`), пакет `com.example.compot` — существующие аккаунты и профили в Firestore продолжат работать.

## Запуск
```bash
cd booklet_flutter
./setup.sh      # flutter create (android), minSdk 23, INTERNET, иконка, pub get
flutter run
```

## Соответствие Kotlin → Flutter
| Kotlin | Flutter |
|---|---|
| Jetpack Compose / Material3 | Flutter Material 3, те же цвета и размеры (`lib/theme`) |
| Room (`books_table`, `users`) | sqflite (`lib/data`) |
| ViewModel + StateFlow | ChangeNotifier + Provider (`lib/viewmodels`) |
| Firebase Auth / Firestore | firebase_auth / cloud_firestore |
| Navigation Compose | Navigator + нижний NavigationBar (`main_shell.dart`) |
| android-pdf-viewer | pdfx |
| iText (извлечение текста) | syncfusion_flutter_pdf |
| SharedPreferences (тема) | shared_preferences |
| Coil | Image.file |
| ActivityResultContracts.GetContent | file_picker |

## Структура
- `lib/screens` — 10 экранов: вход, регистрация, каталог, избранное, поиск, книги, профиль, редактирование профиля, детали книги (Детали/Заметки/Теги), читалка
- `lib/viewmodels` — Auth, Book, Profile, Theme
- `lib/data` — модели, SQLite, репозитории (локальные и Firestore)
