/// Classes that share a utility prefix, e.g. `bg` for `bg-red-500`,
/// `bg-cover` and `-bg-conic-90`.
class UtilityGroup {
  const UtilityGroup(this.name, this.classNames);

  final String name;
  final List<String> classNames;

  /// Groups [classNames] by their first dash-separated segment, ignoring the
  /// leading `-` of negative classes. Groups are sorted by name; within a
  /// group, negative classes follow the others and Tailwind's order is kept.
  static List<UtilityGroup> byPrefix(Iterable<String> classNames) {
    final positive = <String, List<String>>{};
    final negative = <String, List<String>>{};
    for (final name in classNames) {
      final isNegative = name.startsWith('-');
      final bare = isNegative ? name.substring(1) : name;
      final dash = bare.indexOf('-');
      final prefix = dash == -1 ? bare : bare.substring(0, dash);
      (isNegative ? negative : positive)
          .putIfAbsent(prefix, () => [])
          .add(name);
    }
    final prefixes = {...positive.keys, ...negative.keys}.toList()..sort();
    return [
      for (final prefix in prefixes)
        UtilityGroup(prefix, [...?positive[prefix], ...?negative[prefix]]),
    ];
  }

  /// The groups with classes containing [text], keeping only those classes.
  static List<UtilityGroup> filter(List<UtilityGroup> groups, String text) {
    if (text.isEmpty) return groups;
    return [
      for (final group in groups)
        if (group.classNames.where((name) => name.contains(text)).toList()
            case final matches when matches.isNotEmpty)
          UtilityGroup(group.name, matches),
    ];
  }
}
