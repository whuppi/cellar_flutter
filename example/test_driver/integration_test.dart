// Web leg driver — `flutter drive` runs the integration smoke in a real
// browser (Chrome, Firefox or Safari) through its WebDriver server (see
// Makefile test-example-web). The run fails when no test passed, or when the
// browser that ran is not the one the row names (WEB_SMOKE_BROWSER).
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

import 'run_check.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final raw = data?['results'];
    final results = raw is Map
        ? raw.map((k, v) => MapEntry(k.toString(), v as Object?))
        : <String, Object?>{};
    final capabilities = Platform.environment['DRIVER_SESSION_CAPABILITIES'];
    final problem = checkRun(
      results: results,
      capabilitiesJson: capabilities,
      expectedBrowser: Platform.environment['WEB_SMOKE_BROWSER'],
    );
    final passed = results.values.where((v) => v == 'success').length;
    stdout.writeln('web smoke: ${_browserLine(capabilities)}: $passed passed');
    if (problem != null) {
      stderr.writeln('web smoke: $problem');
      exit(1);
    }
  },
  writeResponseOnFailure: true,
);

String _browserLine(String? capabilitiesJson) {
  final name = browserNameOf(capabilitiesJson) ?? 'unknown browser';
  if (capabilitiesJson == null) return name;
  try {
    final decoded = jsonDecode(capabilitiesJson);
    final version = decoded is Map ? decoded['browserVersion'] : null;
    return version is String ? '$name $version' : name;
  } on FormatException {
    return name;
  }
}
