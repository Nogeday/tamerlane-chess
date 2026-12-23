/// Tamerlane Chess AI search engine and platform-conditional runners.
library;

export 'eval.dart';
export 'runner_interface.dart';
export 'runner_io.dart' if (dart.library.js_interop) 'runner_web.dart';
export 'search.dart';
