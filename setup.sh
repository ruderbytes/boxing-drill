#!/usr/bin/env bash
# Menyiapkan folder android/ lalu menerapkan patch untuk audio_service.
set -euo pipefail

flutter create --org com.leafox --project-name boxingdrill --platforms=android .
rm -f test/widget_test.dart

cp android_patch/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
mkdir -p android/app/src/main/kotlin/com/leafox/boxingdrill
cp android_patch/MainActivity.kt android/app/src/main/kotlin/com/leafox/boxingdrill/MainActivity.kt

flutter pub get
echo "Selesai. Jalankan: flutter analyze && flutter test && flutter run"
