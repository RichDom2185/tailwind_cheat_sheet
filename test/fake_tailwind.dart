import 'package:tailwind_cheat_sheet/data/candidate.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';

/// A tiny stand-in for [TailwindEngine], so widget tests don't need the
/// native QuickJS library.
class FakeTailwind implements Tailwind {
  static const _declarations = {
    'p-4': 'padding: 1rem;',
    'px-4': 'padding-inline: 1rem;',
    'mt-4': 'margin-top: 1rem;',
    '-mt-4': 'margin-top: -1rem;',
    'bg-red-500': 'background-color: red;',
    'bg-cover': 'background-size: cover;',
    'flex': 'display: flex;',
    'flex-1': 'flex: 1;',
    'w-1/2': 'width: 50%;',
    'w-1/3': 'width: 33.3333%;',
  };

  bool disposed = false;

  @override
  String get version => '4.0.0';

  @override
  List<String> get classNames => _declarations.keys.toList();

  @override
  List<String> get variants => const ['hover', 'focus', 'md', 'group-hover'];

  @override
  List<String> modifiers(String className) =>
      className == 'bg-red-500' ? const ['5', '10', '50'] : const [];

  @override
  String? css(String candidate) {
    final (:variants, :utility) = splitVariants(candidate);
    final declaration = _declarations[utility];
    if (declaration == null) return null;
    final selector = candidate.replaceAll(':', r'\:').replaceAll('/', r'\/');
    return '.$selector${variants.isEmpty ? '' : ':hover'} {\n  $declaration\n}';
  }

  @override
  void dispose() => disposed = true;
}
