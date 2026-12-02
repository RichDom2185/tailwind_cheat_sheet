import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/main.dart';

import 'fake_tailwind.dart';

void main() {
  Future<FakeTailwind> pumpApp(WidgetTester tester) async {
    final tailwind = FakeTailwind();
    await tester.pumpWidget(MyApp(loadTailwind: () async => tailwind));
    await tester.pumpAndSettle();
    return tailwind;
  }

  Finder inCard(Finder finder) =>
      find.descendant(of: find.byType(Card), matching: finder);

  testWidgets('lists utility groups', (tester) async {
    await pumpApp(tester);

    expect(find.text('Tailwind Cheat Sheet'), findsOneWidget);
    expect(find.text('6 groups · 10 classes · Tailwind CSS v4.0.0'),
        findsOneWidget);
    expect(find.text('bg'), findsOneWidget);
    expect(find.text('p-4'), findsNothing);
  });

  testWidgets('expands a group to show its classes and CSS', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('p'));
    await tester.pump();

    expect(find.text('p-4'), findsOneWidget);
    expect(find.text('padding: 1rem;'), findsOneWidget);
  });

  testWidgets('shows the CSS for what is typed', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'hover:mt');
    await tester.pump();

    expect(find.text('2 classes in 1 group'), findsOneWidget);
    expect(find.byType(Card), findsNothing);

    await tester.enterText(find.byType(TextField), 'hover:mt-4');
    await tester.pump();

    expect(inCard(find.text('hover:mt-4')), findsOneWidget);
    expect(inCard(find.text('.hover\\:mt-4:hover {\n  margin-top: 1rem;\n}')),
        findsOneWidget);
  });

  testWidgets('suggests completions while typing', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'md:bg-red-500/5');
    await tester.pump();

    expect(find.text('md:bg-red-500/50'), findsOneWidget);
    await tester.tap(find.text('md:bg-red-500/50'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'md:bg-red-500/50');
  });

  testWidgets('tapping a class puts it in the search field', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('flex'));
    await tester.pump();
    await tester.tap(find.text('flex-1'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'flex-1');
    expect(inCard(find.text('.flex-1 {\n  flex: 1;\n}')), findsOneWidget);
  });

  testWidgets('disposes of Tailwind with the app', (tester) async {
    final tailwind = await pumpApp(tester);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(tailwind.disposed, isTrue);
  });
}
