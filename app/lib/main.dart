import 'package:flutter/material.dart';

import 'app.dart';
import 'core/device_id.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deviceId = await DeviceId.load();
  runApp(CoinscopeApp(deviceId: deviceId));
}
