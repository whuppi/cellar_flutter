// The web smoke driver's wall: what it accepts and what it refuses.

import 'package:flutter_test/flutter_test.dart';

import '../test_driver/run_check.dart';

const _chrome = '{"browserName":"chrome","browserVersion":"142.0"}';

void main() {
  test('passes when a test passed and the browser agrees', () {
    expect(
      checkRun(
        results: {'a': 'success', 'b': 'success'},
        capabilitiesJson: _chrome,
        expectedBrowser: 'chrome',
      ),
      isNull,
    );
  });

  test('refuses a browser other than the one the row names', () {
    expect(
      checkRun(
        results: {'a': 'success'},
        capabilitiesJson: _chrome,
        expectedBrowser: 'firefox',
      ),
      allOf(contains('firefox'), contains('chrome')),
    );
  });

  test('refuses a run with no capabilities', () {
    expect(
      checkRun(
        results: {'a': 'success'},
        capabilitiesJson: null,
        expectedBrowser: 'chrome',
      ),
      'the driver gave no browser name',
    );
  });

  test('refuses capabilities that are not JSON', () {
    expect(
      checkRun(
        results: {'a': 'success'},
        capabilitiesJson: 'not json',
        expectedBrowser: 'chrome',
      ),
      'the driver gave no browser name',
    );
  });

  test('refuses a run in which no test ran', () {
    expect(
      checkRun(
        results: {},
        capabilitiesJson: _chrome,
        expectedBrowser: 'chrome',
      ),
      'no test ran and passed',
    );
  });

  test('refuses a run in which every test failed', () {
    expect(
      checkRun(
        results: {'a': 'boom', 'b': 'bang'},
        capabilitiesJson: _chrome,
        expectedBrowser: 'chrome',
      ),
      'no test ran and passed',
    );
  });

  test('refuses a run in which one test failed among passes', () {
    expect(
      checkRun(
        results: {'a': 'success', 'b': 'boom', 'c': 'success'},
        capabilitiesJson: _chrome,
        expectedBrowser: 'chrome',
      ),
      '1 test(s) failed',
    );
  });

  test('checks only the results when no browser is expected', () {
    expect(
      checkRun(
        results: {'a': 'success'},
        capabilitiesJson: null,
        expectedBrowser: null,
      ),
      isNull,
    );
  });
}
