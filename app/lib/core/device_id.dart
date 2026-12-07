import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// A random id created once per install and saved on the phone.
///
/// The app has no login, so the backend uses this id to keep each phone's
/// watchlist separate. It identifies the install, not the person.
class DeviceId {
  DeviceId._();

  static const _key = 'coinscope_device_id';

  static Future<String> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && saved.isNotEmpty) return saved;

    final id = generate();
    await prefs.setString(_key, id);
    return id;
  }

  /// 32 random hex characters, e.g. "9f1c2a...".
  static String generate([Random? random]) {
    final rng = random ?? Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
