<!-- Generated file — do not edit by hand; changes here are overwritten. -->

# cellar_flutter

> Instructions for AI coding agents working in this repository — read by Codex, Cursor, Copilot, Aider, Devin, Junie, Gemini and any tool that follows the [agents.md](https://agents.md) convention. Everything an agent needs is in this repository: this file and `./docs/`.

---

## What this tool does

cellar_flutter is the Flutter front door for the pure-Dart `cellar`
object-storage core (a hosted dependency, version-locked). It holds ONLY
what needs the Flutter engine: `openCellar()`, which resolves the
platform storage roots via path_provider (behind a stub-default
conditional import — web builds never compile path_provider) and
returns an opened, ready `Cellar`. The full core API is re-exported, so
one import serves a Flutter app on iOS, Android, macOS, Windows, Linux,
and web. The seven-tab example app, its device-matrix journeys, and the
per-platform integration smoke live here.

The architecture, design and reference docs for this code live in `./docs/`. They are the authority on how it is shaped.

---

## Build and test commands

Run these after every code change. A failing test or analyzer error means the task is not done: never silence it with `// ignore:`, `# noqa` or `--no-verify`; fix the cause.

```bash
make check                # full gate: format + analyze (package + example)
                          # + package tests + example journey matrix
make test                 # openCellar root-resolution tests (flutter test)
make test-example-matrix  # example journeys, six device profiles, host VM
make test-example-macos   # integration smoke on a real platform
make verify-web           # example release-builds for web
```

---

## Code style

- Match the existing code in this repository first: naming, comment density, file layout, idiom.
- A comment explains only what the code cannot say: an invariant, a constraint, a surprising choice that matters, a foot-gun. Never history, dates, doc section numbers, or the code restated in English.
- A rename sweeps every reference in one pass — code, docs, comments, tests, configs — until a search for the old name finds nothing.
- No `TODO` in place of a fix, no empty methods, no placeholder comments.

---

## Tool-specific notes

- **Only engine-bound code lives here.** Anything pure Dart — including
  web code (`package:web` is SDK, not Flutter) — belongs in the
  `cellar` core (its own repo; consumed from pub.dev at the locked
  version). This package exists because path_provider needs the Flutter
  plugin chain.
- **path_provider is imported ONLY in `flutter_roots_native.dart`**,
  behind the conditional import in `flutter_roots.dart` — its API
  returns dart:io types, which don't compile for web. Never import the
  branch files directly.
- **`openCellar` mirrors the core's `Cellar` constructor parameter for
  parameter.** A new core parameter means the same parameter here,
  forwarded, in the same change.
- **The core is a hosted dependency; `pubspec.lock` is the pin.**
  Core changes land and release in whuppi/cellar first; the Dependabot
  bump PR here certifies them against the matrix. For local
  co-development use a gitignored `pubspec_overrides.yaml`
  (`cellar: {path: ../cellar}`).
- **Tests fake path_provider at `PathProviderPlatform.instance`** (the
  platform-interface seam) and assert storage actually lands under the
  fake roots — never just that calls succeed.

---

## Data, secrets and gitignore

`.gitignore` already covers:

- `data/.env` and every other `.env` flavor (only `.env.example`, `.env.template` and `.env.sample` are committed)
- `data/auth/` (captured tokens, cookies, OAuth credentials)
- `data/db/*.sqlite*` (full app state)
- `cookies*.json`, `*.token`, `*.pem`, `*.key`
- `output/`, `debug/`, `logs/`, `cache/`

Never commit a sensitive file even if it is somehow not ignored — tell the maintainer instead. The ignore file is a second line of defense, not the only check.

---

## Working with AI agents

- **Run the test suite before claiming a task is done.** Always.
- **Fix what you find.** A `TODO` is not a fix: fix it in this pass or tell the maintainer.
- **No backwards-compatibility shims** for code that has not shipped. Code assumes the latest schema and contracts; migrations handle old data once.
- **No refactoring "for cleanliness" without a stated reason.** Suggest it before changing surrounding code.
- **No AI co-author lines in commits.** The maintainer is the author.
- **Never force-push a protected branch** (`prod`, `main`, `dev`), and never skip pre-commit hooks.
