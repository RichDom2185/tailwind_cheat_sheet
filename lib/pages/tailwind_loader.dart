import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';

/// Starts Tailwind CSS with [load], shows progress until it's ready, then
/// builds [builder]. Disposes of it when removed.
class TailwindLoader extends StatefulWidget {
  const TailwindLoader({super.key, required this.load, required this.builder});

  final Future<Tailwind> Function() load;
  final Widget Function(BuildContext context, Tailwind tailwind) builder;

  @override
  State<TailwindLoader> createState() => _TailwindLoaderState();
}

class _TailwindLoaderState extends State<TailwindLoader> {
  late final Future<Tailwind> _tailwind = widget.load();

  @override
  void dispose() {
    _tailwind.then<void>(
      (tailwind) => tailwind.dispose(),
      onError: (Object _) {},
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Tailwind>(
      future: _tailwind,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(:final data?) => widget.builder(context, data),
        AsyncSnapshot(:final error?) => Scaffold(
            appBar: AppBar(title: const Text('Tailwind Cheat Sheet')),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText('Tailwind CSS failed to start.\n\n$error'),
            ),
          ),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
