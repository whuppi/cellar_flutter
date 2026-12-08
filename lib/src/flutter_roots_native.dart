import 'package:cellar/cellar.dart';
import 'package:path_provider/path_provider.dart';

/// Resolve [StorageRoots] from path_provider — the official ask on
/// every native platform (this is what makes Android work: its app
/// directories come from the app's own `Context`, which only the app
/// can ask).
///
/// This is the one place of both packages that finds a folder. It
/// answers where and nothing more: what happens under the two folders
/// is `package:cellar`'s.
Future<StorageRoots?> resolveFlutterRoots() async {
  final support = await getApplicationSupportDirectory();
  final cache = await getApplicationCacheDirectory();
  return StorageRoots(support: support.path, cache: cache.path);
}
