import 'package:flutter/foundation.dart';

import '../data/api_client.dart';

/// ChangeNotifier that ignores notifications after dispose, so a request that
/// finishes after the user left the screen cannot crash the app.
abstract class SafeChangeNotifier extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Turns any error into a sentence the UI can show.
String messageFor(Object error) {
  if (error is ApiException) return error.message;
  debugPrint('Unexpected error: $error');
  return 'Something went wrong. Please try again.';
}
