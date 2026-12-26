/// A class as typed, split into its variant prefix and the utility:
/// `md:hover:bg-red-500/50` → `md:hover:` and `bg-red-500/50`.
///
/// Colons inside arbitrary values (`[&:hover]:flex`, `bg-[url(a:b)]`) don't
/// split.
({String variants, String utility}) splitVariants(String candidate) {
  var depth = 0;
  var lastColon = -1;
  for (var i = 0; i < candidate.length; i++) {
    switch (candidate[i]) {
      case '[' || '(':
        depth++;
      case ']' || ')':
        if (depth > 0) depth--;
      case ':' when depth == 0:
        lastColon = i;
    }
  }
  return (
    variants: candidate.substring(0, lastColon + 1),
    utility: candidate.substring(lastColon + 1),
  );
}
