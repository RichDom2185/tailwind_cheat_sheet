import 'package:flutter_test/flutter_test.dart';
import 'package:tailwind_cheat_sheet/data/candidate.dart';
import 'package:tailwind_cheat_sheet/data/css_text.dart';
import 'package:tailwind_cheat_sheet/data/suggestions.dart';
import 'package:tailwind_cheat_sheet/data/utility_group.dart';

import 'fake_tailwind.dart';

void main() {
  group('splitVariants', () {
    test('splits at the last colon', () {
      expect(splitVariants('md:hover:bg-red-500/50'),
          (variants: 'md:hover:', utility: 'bg-red-500/50'));
      expect(splitVariants('p-4'), (variants: '', utility: 'p-4'));
      expect(splitVariants('hover:'), (variants: 'hover:', utility: ''));
    });

    test('ignores colons inside arbitrary values', () {
      expect(splitVariants('[&:hover]:flex'),
          (variants: '[&:hover]:', utility: 'flex'));
      expect(splitVariants('md:bg-[url(a:b)]'),
          (variants: 'md:', utility: 'bg-[url(a:b)]'));
    });
  });

  group('Suggestions', () {
    final suggestions = Suggestions(FakeTailwind());

    test('suggests nothing until a utility is typed', () {
      expect(suggestions.forInput(''), isEmpty);
      expect(suggestions.forInput('hover:'), isEmpty);
    });

    test('suggests variants with a trailing colon', () {
      expect(suggestions.forInput('ho'), ['hover:']);
      expect(suggestions.forInput('md:gr'), ['md:group-hover:']);
    });

    test('keeps the variant prefix on class suggestions', () {
      expect(suggestions.forInput('hover:bg'),
          ['hover:bg-red-500', 'hover:bg-cover']);
    });

    test('puts an exact match first, then prefix, then substring matches', () {
      expect(suggestions.forInput('flex'), ['flex', 'flex-1']);
      expect(suggestions.forInput('mt'), ['mt-4', '-mt-4']);
      expect(suggestions.forInput('red'), ['bg-red-500']);
    });

    test('suggests modifiers after a slash', () {
      expect(suggestions.forInput('md:bg-red-500/5'),
          ['md:bg-red-500/5', 'md:bg-red-500/50']);
    });

    test('treats a slash in a class name as part of the name', () {
      expect(suggestions.forInput('w-1/'), ['w-1/2', 'w-1/3']);
    });
  });

  group('UtilityGroup', () {
    test('groups by prefix, sorted, negatives last', () {
      final groups = UtilityGroup.byPrefix(
          ['-mt-4', 'mt-4', 'p-4', 'px-4', 'flex', 'flex-1', '@container']);
      expect([for (final group in groups) group.name],
          ['@container', 'flex', 'mt', 'p', 'px']);
      expect(groups.firstWhere((group) => group.name == 'mt').classNames,
          ['mt-4', '-mt-4']);
    });

    test('filters to groups with matching classes', () {
      final groups =
          UtilityGroup.byPrefix(['mt-4', 'p-4', 'px-4', 'bg-red-500']);
      final filtered = UtilityGroup.filter(groups, 'p-');
      expect([for (final group in filtered) group.name], ['p']);
      expect(UtilityGroup.filter(groups, ''), same(groups));
      expect(UtilityGroup.filter(groups, 'nope'), isEmpty);
    });
  });

  group('cssRuleBody', () {
    test('returns the declarations of a rule', () {
      expect(cssRuleBody('.p-4 {\n  padding: 1rem;\n}'), 'padding: 1rem;');
      expect(
        cssRuleBody(
            '.text-sm {\n  font-size: 0.875rem;\n  line-height: 1.5;\n}'),
        'font-size: 0.875rem;\nline-height: 1.5;',
      );
    });

    test('keeps nested rules, outdented', () {
      expect(
        cssRuleBody(
            '.container {\n  width: 100%;\n  @media (width >= 40rem) {\n'
            '    max-width: 40rem;\n  }\n}'),
        'width: 100%;\n@media (width >= 40rem) {\n  max-width: 40rem;\n}',
      );
    });

    test('returns CSS without a rule as is', () {
      expect(cssRuleBody(''), '');
      expect(cssRuleBody('color: red;'), 'color: red;');
    });
  });

  test('formatCount adds thousands separators', () {
    expect(formatCount(7), '7');
    expect(formatCount(169), '169');
    expect(formatCount(23286), '23,286');
    expect(formatCount(1000000), '1,000,000');
  });
}
