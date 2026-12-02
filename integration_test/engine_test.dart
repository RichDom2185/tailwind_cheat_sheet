// Runs Tailwind's compiler in the app's real JavaScript engine (QuickJS via
// jsf) on a device or desktop:
//
//   flutter test integration_test -d macos
//   flutter test integration_test -d <android device id>

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';
import 'package:tailwind_cheat_sheet/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads Tailwind CSS and generates annotated CSS', (tester) async {
    final stopwatch = Stopwatch()..start();
    final engine = await tester.runAsync(TailwindEngine.load);
    debugPrint('TailwindEngine.load took ${stopwatch.elapsedMilliseconds}ms');
    addTearDown(engine!.dispose);

    expect(engine.version, startsWith('4.'));
    expect(engine.classNames.length, greaterThan(20000));
    expect(engine.variants, containsAll(['hover', 'md', 'group-hover', '@lg']));
    expect(engine.modifiers('bg-red-500'), contains('50'));

    expect(engine.css('p-4'),
        '.p-4 {\n  padding: calc(var(--spacing) * 4) /* 1rem = 16px */;\n}');
    final hover = engine.css('md:hover:bg-red-500/50')!;
    expect(hover, contains('@media (width >= 48rem /* 768px */)'));
    expect(hover,
        contains('var(--color-red-500) /* oklch(63.7% 0.237 25.331) */'));
    expect(engine.css('grid-cols-[1fr_auto]'),
        contains('grid-template-columns: 1fr auto;'));
    expect(engine.css('not-a-class'), isNull);

    stopwatch.reset();
    for (final name in engine.classNames.take(1000)) {
      expect(engine.css(name), isNotNull, reason: name);
    }
    debugPrint('CSS for 1000 classes took ${stopwatch.elapsedMilliseconds}ms');
  });

  testWidgets('searching shows the CSS for the typed class', (tester) async {
    await tester.pumpWidget(const MyApp());
    for (var i = 0; i < 100 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }

    // Set the text through the controller: under `flutter drive --profile`,
    // tester.enterText() doesn't reach the field.
    tester.widget<TextField>(find.byType(TextField)).controller!.text =
        'md:hover:bg-red-500/50';
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(Card),
        matching: find.textContaining('@media (width >= 48rem /* 768px */)'),
      ),
      findsOneWidget,
    );
  });
}
