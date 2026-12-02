import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/controllers/home_page_controller.dart';
import 'package:tailwind_cheat_sheet/data/css_text.dart';
import 'package:tailwind_cheat_sheet/data/utility_group.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';

TextStyle? _code(TextStyle? style) => style?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier New'],
    );

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.tailwind});

  final Tailwind tailwind;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomePageController _controller =
      HomePageController(widget.tailwind);
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showInSearch(String className) {
    _controller.select(className);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Tailwind Cheat Sheet'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: _SearchField(controller: _controller),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final css = _controller.queryCss;
                final header = <Widget>[
                  if (css != null)
                    _CssCard(candidate: _controller.query, css: css),
                  _Summary(controller: _controller),
                ];
                final entries = _controller.entries;
                return ListView.builder(
                  controller: _scrollController,
                  itemCount: header.length + entries.length,
                  itemBuilder: (context, index) {
                    if (index < header.length) return header[index];
                    return switch (entries[index - header.length]) {
                      GroupHeaderEntry(:final group, :final expanded) =>
                        _GroupHeader(
                          group: group,
                          expanded: expanded,
                          onTap: () => _controller.toggle(group.name),
                        ),
                      ClassEntry(:final className) => _ClassRow(
                          className: className,
                          css: _controller.css(className),
                          onTap: () => _showInSearch(className),
                        ),
                    };
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final HomePageController controller;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      textEditingController: controller.searchController,
      focusNode: controller.searchFocusNode,
      optionsMaxHeight: 320,
      optionsBuilder: (value) => controller.suggestions.forInput(value.text),
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
        return ListenableBuilder(
          listenable: textController,
          builder: (context, _) => TextField(
            controller: textController,
            focusNode: focusNode,
            autocorrect: false,
            enableSuggestions: false,
            smartDashesType: SmartDashesType.disabled,
            smartQuotesType: SmartQuotesType.disabled,
            style: _code(Theme.of(context).textTheme.bodyLarge),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search or type a class, e.g. hover:bg-sky-500/50',
              suffixIcon: textController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.clear),
                      onPressed: textController.clear,
                    ),
            ),
            onSubmitted: (_) => onFieldSubmitted(),
          ),
        );
      },
    );
  }
}

/// The full CSS for what's in the search field.
class _CssCard extends StatelessWidget {
  const _CssCard({required this.candidate, required this.css});

  final String candidate;
  final String css;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(candidate, style: _code(textTheme.titleMedium)),
            const SizedBox(height: 8),
            SelectableText(
              css.isEmpty ? '/* No CSS */' : css,
              style: _code(textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.controller});

  final HomePageController controller;

  @override
  Widget build(BuildContext context) {
    final groups = controller.groups.length;
    final classes = formatCount(controller.classCount);
    final text = controller.filter.isEmpty
        ? '$groups groups · $classes classes · '
            'Tailwind CSS v${controller.tailwind.version}'
        : groups == 0
            ? 'No classes contain “${controller.filter}”'
            : '$classes ${controller.classCount == 1 ? 'class' : 'classes'} '
                'in $groups ${groups == 1 ? 'group' : 'groups'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.group,
    required this.expanded,
    required this.onTap,
  });

  final UtilityGroup group;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
      title: Text(group.name, style: _code(textTheme.titleMedium)),
      trailing: Text(
        formatCount(group.classNames.length),
        style: textTheme.bodySmall,
      ),
      onTap: onTap,
    );
  }
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({
    required this.className,
    required this.css,
    required this.onTap,
  });

  final String className;
  final String? css;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsetsDirectional.only(start: 56, end: 16),
      title: Text(className, style: _code(textTheme.bodyMedium)),
      subtitle: Text(
        cssRuleBody(css ?? ''),
        style: _code(textTheme.bodySmall),
      ),
      onTap: onTap,
    );
  }
}
