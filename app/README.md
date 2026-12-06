# Coinscope app (Flutter)

See the [main README](../README.md) for setup, architecture and design notes.

Quick start (backend running on port 3000):

```bash
flutter create --org com.coinscope --project-name coinscope --platforms android,ios .
dart run tool/patch_platforms.dart
flutter pub get
flutter analyze
flutter test
flutter run
```
