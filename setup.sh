#!/usr/bin/env bash
# Создаёт Android-обвязку Flutter-проекта (package com.example.compot) и ставит зависимости.
set -e
cd "$(dirname "$0")"
TMP=$(mktemp -d)
cp -r lib "$TMP/lib"; cp pubspec.yaml "$TMP/pubspec.yaml"
flutter create . --org com.example --project-name compot --platforms android
rm -rf lib && cp -r "$TMP/lib" lib && cp "$TMP/pubspec.yaml" pubspec.yaml
rm -f test/widget_test.dart

MANIFEST=android/app/src/main/AndroidManifest.xml
# интернет-доступ для Firebase + название приложения
grep -q "android.permission.INTERNET" "$MANIFEST" || \
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET" />\n    <application#' "$MANIFEST"
sed -i 's#android:label="[^"]*"#android:label="Booklet"#' "$MANIFEST"

# Firebase требует minSdk >= 23
for f in android/app/build.gradle android/app/build.gradle.kts; do
  [ -f "$f" ] && sed -i -E 's/minSdk(Version)?( =|) *flutter\.minSdkVersion/minSdk\1\2 23/' "$f"
done

flutter pub get
dart run flutter_launcher_icons
echo "Готово. Запуск: flutter run"
