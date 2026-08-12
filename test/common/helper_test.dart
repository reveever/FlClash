import 'package:fl_clash/common/helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Helper port validation', () {
    test('uses the fork default port', () {
      expect(defaultHelperPort, 47898);
    });

    test('accepts only the configurable port range', () {
      expect(isValidHelperPort(minHelperPort), true);
      expect(isValidHelperPort(maxHelperPort), true);
      expect(isValidHelperPort(minHelperPort - 1), false);
      expect(isValidHelperPort(maxHelperPort + 1), false);
    });

    test('ignores disabled proxy ports when checking conflicts', () {
      expect(isHelperPortConflict(47898, [0, 7890, 7891]), false);
      expect(isHelperPortConflict(47898, [0, 7890, 47898]), true);
    });
  });
}
