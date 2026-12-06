// Run once after `flutter create .` to let the app talk to the local backend:
//
//   dart run tool/patch_platforms.dart
//
// Android: adds the INTERNET permission (needed for release builds) and allows
//          plain http:// so the app can reach http://10.0.2.2:3000 or your
//          laptop's IP. Not needed if the backend is deployed over https.
// iOS:     allows http:// to local network addresses.
//
// Safe to run more than once.
import 'dart:io';

void main() {
  _patchAndroid();
  _patchIos();
}

void _patchAndroid() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stdout.writeln('Android manifest not found. Run `flutter create .` first.');
    return;
  }
  var xml = file.readAsStringSync();
  final original = xml;

  if (!xml.contains('android.permission.INTERNET')) {
    xml = xml.replaceFirst(
      '<application',
      '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
    );
  }
  if (!xml.contains('usesCleartextTraffic')) {
    xml = xml.replaceFirst(
      '<application',
      '<application\n        android:usesCleartextTraffic="true"',
    );
  }
  xml = xml.replaceFirst('android:label="coinscope"', 'android:label="Coinscope"');

  if (xml == original) {
    stdout.writeln('Android: already patched.');
  } else {
    file.writeAsStringSync(xml);
    stdout.writeln('Android: added INTERNET permission and cleartext (http) access.');
  }
}

void _patchIos() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) {
    stdout.writeln('iOS Info.plist not found (fine if you only build Android).');
    return;
  }
  var plist = file.readAsStringSync();
  if (plist.contains('NSAppTransportSecurity')) {
    stdout.writeln('iOS: already patched.');
    return;
  }
  const entry = '''
	<key>NSAppTransportSecurity</key>
	<dict>
		<key>NSAllowsLocalNetworking</key>
		<true/>
	</dict>
''';
  final end = plist.lastIndexOf('</dict>');
  if (end == -1) {
    stdout.writeln('iOS: unexpected Info.plist format, skipped.');
    return;
  }
  plist = '${plist.substring(0, end)}$entry${plist.substring(end)}';
  file.writeAsStringSync(plist);
  stdout.writeln('iOS: allowed http:// to local network addresses.');
}
