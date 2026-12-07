import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

/// Параметры Firebase-проекта compot-8daee (из google-services.json Kotlin-приложения).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Для этой платформы Firebase не настроен. Добавьте приложение в консоли Firebase '
          'и выполните `flutterfire configure`.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBreZc73t0udr_E2tySUNn649KAQIRPGJU',
    appId: '1:652493962288:android:74a6446e4fed50284381f5',
    messagingSenderId: '652493962288',
    projectId: 'compot-8daee',
    storageBucket: 'compot-8daee.firebasestorage.app',
  );
}
