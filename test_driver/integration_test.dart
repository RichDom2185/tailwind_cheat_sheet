// Runs integration_test/ in profile mode, for timings close to a release
// build (debug builds compile QuickJS without optimizations):
//
//   flutter drive --profile -d macos \
//     --driver=test_driver/integration_test.dart \
//     --target=integration_test/engine_test.dart
//
// On Android, Flutter's profile build type is debuggable, so CMake still
// compiles QuickJS without optimizations; use --release for real timings.

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
