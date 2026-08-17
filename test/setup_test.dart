import 'package:test/test.dart';

import '../setup.dart' as setup;

void main() {
  group('setup.dart', () {
    test('parses -v as verbose mode', () {
      final results = setup.createSetupArgParser().parse(['android', '-v']);

      expect(results['verbose'], isTrue);
      expect(results.rest, ['android']);
    });

    test('accepts dev application environment', () {
      final results = setup.createSetupArgParser().parse([
        'android',
        '--env',
        'dev',
      ]);

      expect(results['env'], 'dev');
    });

    test('parses a fork release revision', () {
      final results = setup.createSetupArgParser().parse([
        'windows',
        '--fork-revision',
        'r3',
      ]);

      expect(results['fork-revision'], 'r3');
      expect(
        setup.isValidForkRevision(results['fork-revision'] as String),
        isTrue,
      );
    });

    test('rejects malformed fork release revisions', () {
      expect(setup.isValidForkRevision(''), isTrue);
      expect(setup.isValidForkRevision('r1'), isTrue);
      expect(setup.isValidForkRevision('r0'), isFalse);
      expect(setup.isValidForkRevision('v0.8.95-r1'), isFalse);
    });

    test('Flutter build environment does not depend on Core SHA256', () {
      expect(setup.createBuildEnvironment('dev'), {'APP_ENV': 'dev'});
    });

    test('adds a fork revision to the Flutter build environment', () {
      expect(setup.createBuildEnvironment('stable', forkRevision: 'r1'), {
        'APP_ENV': 'stable',
        'FORK_REVISION': 'r1',
      });
    });

    test('omits verbose from flutter build args by default', () {
      final args = setup.createFlutterBuildArgs(
        platform: 'android',
        verbose: false,
      );

      expect(args, ['dart-define-from-file=env.json', 'split-per-abi']);
    });

    test('adds verbose to flutter build args with -v', () {
      final args = setup.createFlutterBuildArgs(
        platform: 'android',
        verbose: true,
      );

      expect(args, [
        'verbose',
        'dart-define-from-file=env.json',
        'split-per-abi',
      ]);
    });
  });
}
