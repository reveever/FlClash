import 'package:fl_clash/common/package.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatAppVersion', () {
    test('keeps the upstream version without a fork revision', () {
      expect(formatAppVersion('0.8.94', revision: ''), '0.8.94');
    });

    test('appends the fork revision', () {
      expect(formatAppVersion('0.8.94', revision: 'r3'), '0.8.94-r3');
    });
  });
}
