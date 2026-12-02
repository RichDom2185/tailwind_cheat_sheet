import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:jsf/jsf.dart';

/// What the app needs from Tailwind CSS. [TailwindEngine] answers it with
/// Tailwind's own compiler; tests can use a fake.
abstract interface class Tailwind {
  /// The bundled Tailwind CSS version, e.g. `4.3.5`.
  String get version;

  /// Every class of the default theme, in Tailwind's order.
  List<String> get classNames;

  /// Variant prefixes without the trailing colon, e.g. `hover`, `md`,
  /// `group-hover`.
  List<String> get variants;

  /// The modifiers [className] accepts, e.g. `50` for `bg-red-500/50`.
  List<String> modifiers(String className);

  /// The CSS Tailwind generates for [candidate], annotated with resolved
  /// theme values, or null if Tailwind doesn't recognize it.
  String? css(String candidate);

  void dispose();
}

/// Runs the Tailwind CSS compiler bundled in [assetPath] (built from `js/`
/// with `pnpm run build`) in QuickJS, or in the browser on Flutter Web.
class TailwindEngine implements Tailwind {
  TailwindEngine._(
    this._runtime, {
    required this.version,
    required this.classNames,
    required this.variants,
  });

  static const assetPath = 'assets/tailwind/engine.js';

  /// Evaluates the bundle and loads Tailwind's design system for the default
  /// config. This runs synchronously on the calling isolate once the asset is
  /// loaded.
  static Future<TailwindEngine> load({AssetBundle? bundle}) async {
    final source = await (bundle ?? rootBundle).loadString(assetPath);
    final runtime = JsRuntime();
    try {
      runtime.eval(source, filename: assetPath);
      await runtime.evalAsync('TailwindEngine.init()');
      return TailwindEngine._(
        runtime,
        version: runtime.eval('TailwindEngine.version') as String,
        classNames: _decodeList(runtime.eval('TailwindEngine.classNames()')),
        variants: _decodeList(runtime.eval('TailwindEngine.variants()')),
      );
    } catch (_) {
      runtime.dispose();
      rethrow;
    }
  }

  final JsRuntime _runtime;
  final Map<String, String?> _css = {};
  final Map<String, List<String>> _modifiers = {};

  @override
  final String version;

  @override
  final List<String> classNames;

  @override
  final List<String> variants;

  @override
  List<String> modifiers(String className) => _modifiers.putIfAbsent(
        className,
        () =>
            _decodeList(_runtime.call('TailwindEngine.modifiers', [className])),
      );

  @override
  String? css(String candidate) => _css.putIfAbsent(
        candidate,
        () => _runtime.call('TailwindEngine.css', [candidate]) as String?,
      );

  @override
  void dispose() => _runtime.dispose();

  static List<String> _decodeList(Object? json) =>
      (jsonDecode(json! as String) as List<dynamic>).cast<String>();
}
