/// The body of the first rule in [css] without its selector and braces, so a
/// list row can show just the declarations:
///
/// ```css
/// .p-4 {
///   padding: calc(var(--spacing) * 4) /* 1rem = 16px */;
/// }
/// ```
///
/// becomes `padding: calc(var(--spacing) * 4) /* 1rem = 16px */;`.
String cssRuleBody(String css) {
  final lines = css.split('\n');
  final open = lines.indexWhere((line) => line.endsWith('{'));
  if (open == -1) return css;
  final indent = lines[open].substring(
    0,
    lines[open].length - lines[open].trimLeft().length,
  );
  final close = lines.indexOf('$indent}', open + 1);
  if (close == -1) return css;
  final bodyIndent = indent.length + 2;
  return [
    for (final line in lines.sublist(open + 1, close))
      line.length >= bodyIndent && line.substring(0, bodyIndent).trim().isEmpty
          ? line.substring(bodyIndent)
          : line.trimLeft(),
  ].join('\n');
}

/// [count] with thousands separators: 23286 → `23,286`.
String formatCount(int count) {
  final digits = count.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
