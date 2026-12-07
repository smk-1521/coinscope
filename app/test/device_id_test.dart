import 'dart:math';

import 'package:coinscope/core/device_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generates a 32-character hex id that the backend accepts', () {
    final id = DeviceId.generate();
    expect(id, hasLength(32));
    expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(id), isTrue);
  });

  test('ids are random', () {
    expect(DeviceId.generate(Random(1)), isNot(DeviceId.generate(Random(2))));
  });
}
