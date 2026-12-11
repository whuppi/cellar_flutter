# ═══════════════════════════════════════════════════════════════════
# SDK resolution
#
# Uses fvm by default (.fvmrc pins the version). Contributors without
# fvm can override:  make check DART=dart FLUTTER=flutter
# ═══════════════════════════════════════════════════════════════════

DART    ?= fvm dart
FLUTTER ?= fvm flutter
TEST_RESULTS_DIR ?= test-results
TIMEOUT := $(if $(CI),--timeout=30x,)
VERBOSE := $(if $(CI),--verbose,)

.PHONY: check hooks support support-write \
        analyze analyze-floor format lint-shell platforms test-guards test \
        test-example test-example-matrix test-example-macos test-example-device \
        test-example-android test-example-ios test-example-linux \
        test-example-windows test-example-web \
        verify-android verify-ios verify-macos verify-linux \
        verify-windows verify-web \
        clean

# ═══════════════════════════════════════════════════════════════════
# § 1 — Gate
#
# make check    Full local gate before PR.
# make hooks    Activate the family repo's git hooks. Run once after
#               cloning — they stay dormant otherwise. Idempotent.
# ═══════════════════════════════════════════════════════════════════

# support:begin make-check
check: format analyze analyze-floor lint-shell platforms test-guards support test test-example-matrix
# support:end make-check

# The support file against what was written from it: the lists of ci.yml and
# full-test.yml, the `check:` line above and docs/SUPPORT.md. `make
# support-write` writes them again after a change of tool/support.yaml.
support:
	@$(DART) pub get --directory=tool/support_matrix > /dev/null
	@$(DART) run tool/support_matrix/bin/support_matrix.dart check
support-write:
	@$(DART) pub get --directory=tool/support_matrix > /dev/null
	@$(DART) run tool/support_matrix/bin/support_matrix.dart write

# make test-guards  The changelog bullet wall.
test-guards:
	@./tool/check_changelog_shape.sh

hooks:
	@git config core.hooksPath .githooks
	@echo "✓ git hooks active (core.hooksPath → .githooks)"

# ═══════════════════════════════════════════════════════════════════
# § 2 — Analyze
#
# make format   Formatter in check mode — fails on unformatted files. The
#               formatter reads analysis_options.yaml, which needs the
#               resolved packages, so a fresh clone resolves them first.
# make analyze  dart analyze --fatal-infos over the package + example.
# ═══════════════════════════════════════════════════════════════════

# The package's own Dart: what `format` and `analyze` read. The Dart under
# tool/ is stamped from whuppi/ci, where it is formatted, analyzed and tested:
# formatting it here would make every copy drift, and analyzing it here needs
# the tool's own packages, which a run that only analyzes has not fetched.
FORMAT_DIRS := lib test example

format:
	@echo "=== Flutter: pub get ==="
	@$(FLUTTER) pub get >/dev/null
	$(DART) format --output=none --set-exit-if-changed $(FORMAT_DIRS)

analyze:
	@DART="$(DART)" FLUTTER="$(FLUTTER)" ANALYZE_DIRS="lib test" bash tool/analyze_core.sh

# Floor-analyze: prove the pubspec's LOWER bounds actually work, then
# restore the lockfile so the working tree is untouched.
analyze-floor:
	@cp pubspec.lock .pubspec.lock.floor-backup
	$(FLUTTER) pub downgrade
	$(DART) analyze lib
	@mv .pubspec.lock.floor-backup pubspec.lock
	@$(FLUTTER) pub get >/dev/null
	@echo "✓ floor analyze clean (lockfile restored)"

# pana's platform attribution — all six targets must survive the
# conditional-import walk (the stub default is what makes web attribute).
# The cellar core is a published hosted dep, so pana resolves it exactly
# as pub.dev will.
platforms:
	@DART="$(DART)" EXPECTED_PLATFORMS="android ios linux macos windows web" bash tool/platforms_gate.sh

lint-shell:
	@bash tool/lint_shell.sh

# ═══════════════════════════════════════════════════════════════════
# § 3 — Test
#
# make test     The package's own tests (openCellar root resolution).
# ═══════════════════════════════════════════════════════════════════

test:
	@echo "=== cellar_flutter: package tests ==="
	@mkdir -p $(TEST_RESULTS_DIR)
	$(FLUTTER) test $(VERBOSE) $(TIMEOUT) --file-reporter json:$(TEST_RESULTS_DIR)/unit.json

# ═══════════════════════════════════════════════════════════════════
# § 3b — Example tests
#
# make test-example-matrix   Host-VM journeys: the example UI driven end
#                            to end through the real storage stack on an
#                            in-memory disk, across every device profile.
#                            Also runs the rest of example/test, the web
#                            driver's check. No device needed — part of check.
# make test-example-macos    Integration smoke on macOS (real filesystem
#                            through the real path_provider).
# make test-example-device   Integration smoke on DEVICE=<id>.
#
# make test-example-<plat>   Integration smoke on one real target
#                            (android / ios / linux / windows / web). The
#                            per-platform CI matrix (full-test) runs
#                            these. Android + iOS run on the booted
#                            emulator/simulator (no -d); the Android
#                            report lands at test-results/int-android.json,
#                            which the emulator teardown-watchdog
#                            reconciles.
# make verify-<plat>         Release build of the example — proves both
#                            packages build and link on that target.
# ═══════════════════════════════════════════════════════════════════

test-example: test-example-matrix test-example-macos

test-example-matrix:
	@echo "=== Example: host tests (journeys on every device profile, and the web driver's check) ==="
	cd example && $(FLUTTER) test $(VERBOSE) $(TIMEOUT) test

test-example-macos:
	@echo "=== Example: integration smoke on macOS ==="
	cd example && $(FLUTTER) test $(TIMEOUT) integration_test/cellar_smoke_test.dart -d macos

test-example-device:
	@echo "=== Example: integration smoke on device=$(DEVICE) ==="
	cd example && $(FLUTTER) test $(TIMEOUT) integration_test/cellar_smoke_test.dart -d $(DEVICE)

# Android + iOS run on the connected/booted device — no -d. CI boots the
# emulator/simulator via the make-target capabilities. The Android JSON
# report is what the emulator watchdog's reconciler reads.
test-example-android:
	@echo "=== Example: Android ==="
	@mkdir -p $(TEST_RESULTS_DIR)
	cd example && $(FLUTTER) test $(VERBOSE) $(TIMEOUT) integration_test/cellar_smoke_test.dart --file-reporter json:../$(TEST_RESULTS_DIR)/int-android.json

test-example-ios:
	@echo "=== Example: iOS ==="
	@mkdir -p $(TEST_RESULTS_DIR)
	cd example && $(FLUTTER) test $(VERBOSE) $(TIMEOUT) integration_test/cellar_smoke_test.dart --file-reporter json:../$(TEST_RESULTS_DIR)/int-ios.json

test-example-linux:
	@echo "=== Example: Linux ==="
	$(call ensure_gtk)
	@mkdir -p $(TEST_RESULTS_DIR)
	cd example && $(FLUTTER) test $(VERBOSE) $(TIMEOUT) integration_test/cellar_smoke_test.dart -d linux --file-reporter json:../$(TEST_RESULTS_DIR)/int-linux.json

test-example-windows:
	@echo "=== Example: Windows ==="
	@mkdir -p $(TEST_RESULTS_DIR)
	cd example && $(FLUTTER) test $(VERBOSE) $(TIMEOUT) integration_test/cellar_smoke_test.dart -d windows --file-reporter json:../$(TEST_RESULTS_DIR)/int-windows.json

# Web integration runs through flutter drive (-d web-server) in one browser,
# started by its WebDriver server: tool/web_driver.sh starts the server, runs
# the drive, and stops it. BROWSER picks the browser, Chrome by default, so a
# local run is unchanged; a row of the support file passes it as an argument
# (`make test-example-web BROWSER=firefox`). What a browser needs on a CI
# machine comes from the row (`firefox: true`, `safari: true`), never from here. Chrome alone takes
# --no-sandbox; flutter drive hands every browser flag to the browser it starts.
BROWSER ?= chrome
WEB_DRIVE_FLAGS = $(if $(filter chrome,$(BROWSER)),--web-browser-flag=--no-sandbox,)

test-example-web:
	@echo "=== Example: Web in $(BROWSER) (integration smoke via flutter drive) ==="
	@mkdir -p $(TEST_RESULTS_DIR)
	@WEB_SMOKE_BROWSER=$(BROWSER) bash tool/web_driver.sh $(BROWSER) 4444 -- sh -c 'cd example && $(FLUTTER) drive \
	    --driver=test_driver/integration_test.dart \
	    --target=integration_test/cellar_smoke_test.dart \
	    -d web-server \
	    --browser-name=$(BROWSER) \
	    --driver-port=4444 \
	    $(WEB_DRIVE_FLAGS)'

# ── Verify: release builds of the example ──
verify-android:
	@echo "=== Verify: Android ==="
	cd example && $(FLUTTER) build apk --release $(VERBOSE)

verify-ios:
	@echo "=== Verify: iOS ==="
	cd example && $(FLUTTER) build ios --release --no-codesign $(VERBOSE)

verify-macos:
	@echo "=== Verify: macOS ==="
	cd example && $(FLUTTER) build macos --release $(VERBOSE)

verify-linux:
	@echo "=== Verify: Linux ==="
	$(call ensure_gtk)
	cd example && $(FLUTTER) build linux --release $(VERBOSE)

verify-windows:
	@echo "=== Verify: Windows ==="
	cd example && $(FLUTTER) build windows --release $(VERBOSE)

verify-web:
	@echo "=== Verify: Web (dart2js + dart2wasm) ==="
	@FLUTTER="$(FLUTTER)" bash tool/verify_web_gate.sh

# ═══════════════════════════════════════════════════════════════════
# § 3c — Build helpers
# ═══════════════════════════════════════════════════════════════════

# Linux desktop builds need GTK 3 and ninja. CI installs them before the
# target runs (the `linux-packages` input of its matrix row); a dev machine
# gets the exact install command instead of a surprise download.
define ensure_gtk
	@command -v pkg-config >/dev/null && pkg-config --exists gtk+-3.0 || { \
		echo "Error: libgtk-3-dev not found. Run: sudo apt-get install -y ninja-build libgtk-3-dev"; exit 1; }
endef

# ═══════════════════════════════════════════════════════════════════
# § 4 — Clean
# ═══════════════════════════════════════════════════════════════════

clean:
	$(FLUTTER) clean
	rm -rf $(TEST_RESULTS_DIR)
