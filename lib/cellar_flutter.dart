/// The Flutter front door for `package:cellar`.
///
/// `openCellar` resolves the platform storage roots (via path_provider
/// on native; web uses IndexedDB and needs none) and returns an opened
/// `Cellar` — one identical call on every platform. The full cellar API
/// is re-exported, so this is the only import a Flutter app needs.
///
/// That is all this package holds. How bytes are stored on each system
/// is `package:cellar`'s; this package only says where a Flutter app
/// stores. A storage feature belongs in the core, so that a server and a
/// command-line tool get it too (cellar's `docs/ARCHITECTURE.md`, "How
/// and where").
library;

export 'package:cellar/cellar.dart';

export 'src/open_cellar.dart';
