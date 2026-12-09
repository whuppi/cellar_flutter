import 'dart:convert';

/// What is wrong with a web smoke run, or null when it proved what its row
/// claims: at least one test passed, and the browser that ran it is the one
/// the row names.
String? checkRun({
  required Map<String, Object?> results, // test name -> 'success' or a failure
  required String? capabilitiesJson, // DRIVER_SESSION_CAPABILITIES
  required String? expectedBrowser, // WEB_SMOKE_BROWSER
}) {
  if (expectedBrowser != null && expectedBrowser.isNotEmpty) {
    final name = browserNameOf(capabilitiesJson);
    if (name == null) return 'the driver gave no browser name';
    if (name.toLowerCase() != expectedBrowser.toLowerCase()) {
      return 'the row names $expectedBrowser, the driver ran $name';
    }
  }
  final passed = results.values.where((v) => v == 'success').length;
  if (passed == 0) return 'no test ran and passed';
  final failed = results.length - passed;
  if (failed > 0) return '$failed test(s) failed';
  return null;
}

/// The `browserName` the driver's session capabilities carry, or null when
/// [capabilitiesJson] is missing, not JSON, or has no string `browserName`.
String? browserNameOf(String? capabilitiesJson) {
  if (capabilitiesJson == null) return null;
  try {
    final decoded = jsonDecode(capabilitiesJson);
    if (decoded is Map && decoded['browserName'] is String) {
      return decoded['browserName'] as String;
    }
  } on FormatException {
    return null;
  }
  return null;
}
