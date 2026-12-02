import 'package:tailwind_cheat_sheet/data/candidate.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';

/// Autocomplete options for the search field, built from Tailwind's own
/// class, variant and modifier lists.
class Suggestions {
  Suggestions(this._tailwind);

  final Tailwind _tailwind;
  late final Set<String> _classNameSet = _tailwind.classNames.toSet();

  static const limit = 50;
  static const _variantLimit = 8;

  /// Options for [input], each the full text the field should hold:
  ///
  /// - `bg-red-500/5` → modifiers: `bg-red-500/5`, `bg-red-500/50`, …
  /// - `ho` → variants: `hover:`
  /// - `hover:bg-re` → classes that start with `bg-re`, then classes that
  ///   contain it, keeping the `hover:` prefix.
  List<String> forInput(String input) {
    final (:variants, :utility) = splitVariants(input.trim());
    if (utility.isEmpty) return const [];

    final options = <String>{};
    void add(String option) {
      if (options.length < limit) options.add(option);
    }

    final slash = utility.lastIndexOf('/');
    if (slash > 0) {
      final base = utility.substring(0, slash);
      final typed = utility.substring(slash + 1);
      for (final modifier in _tailwind.modifiers(base)) {
        if (modifier.startsWith(typed)) add('$variants$base/$modifier');
      }
    }

    if (_classNameSet.contains(utility)) add('$variants$utility');

    var variantCount = 0;
    for (final variant in _tailwind.variants) {
      if (variantCount == _variantLimit) break;
      if (variant.startsWith(utility)) {
        add('$variants$variant:');
        variantCount++;
      }
    }

    final classNames = _tailwind.classNames;
    for (final name in classNames) {
      if (options.length == limit) break;
      if (name.startsWith(utility)) add('$variants$name');
    }
    for (final name in classNames) {
      if (options.length == limit) break;
      if (name.contains(utility)) add('$variants$name');
    }
    return options.toList();
  }
}
