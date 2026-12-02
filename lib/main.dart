import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';
import 'package:tailwind_cheat_sheet/pages/home_page.dart';
import 'package:tailwind_cheat_sheet/pages/tailwind_loader.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.loadTailwind = TailwindEngine.load});

  /// Starts Tailwind CSS. Tests pass a fake.
  final Future<Tailwind> Function() loadTailwind;

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      themeMode: ThemeMode.dark,
      title: 'Tailwind Cheat Sheet',
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: TailwindLoader(
        load: loadTailwind,
        builder: (context, tailwind) => HomePage(tailwind: tailwind),
      ),
    );
  }
}
