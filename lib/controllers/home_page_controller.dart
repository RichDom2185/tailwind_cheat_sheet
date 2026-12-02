import 'package:material_ui/material_ui.dart';
import 'package:tailwind_cheat_sheet/data/candidate.dart';
import 'package:tailwind_cheat_sheet/data/suggestions.dart';
import 'package:tailwind_cheat_sheet/data/utility_group.dart';
import 'package:tailwind_cheat_sheet/engine/tailwind.dart';

/// A row of the home page list: a group header, or a class in an expanded
/// group.
sealed class HomeListEntry {
  const HomeListEntry();
}

class GroupHeaderEntry extends HomeListEntry {
  const GroupHeaderEntry(this.group, {required this.expanded});

  final UtilityGroup group;
  final bool expanded;
}

class ClassEntry extends HomeListEntry {
  const ClassEntry(this.className);

  final String className;
}

class HomePageController extends ChangeNotifier {
  HomePageController(this.tailwind)
      : suggestions = Suggestions(tailwind),
        _allGroups = UtilityGroup.byPrefix(tailwind.classNames) {
    _groups = _allGroups;
    _rebuildEntries();
    searchController.addListener(_onSearchChanged);
  }

  final Tailwind tailwind;
  final Suggestions suggestions;
  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  final List<UtilityGroup> _allGroups;
  late List<UtilityGroup> _groups;
  late List<HomeListEntry> _entries;
  String _query = '';
  String _filter = '';

  /// Groups toggled away from their default state: collapsed is the default
  /// while browsing, expanded while filtering.
  final Set<String> _toggled = {};

  /// The search field's text, trimmed.
  String get query => _query;

  /// The utility part of [query] that the list is filtered by: `bg-red` for
  /// `hover:bg-red`.
  String get filter => _filter;

  /// The CSS for [query], or null if it's empty or Tailwind doesn't
  /// recognize it.
  String? get queryCss => _query.isEmpty ? null : tailwind.css(_query);

  List<UtilityGroup> get groups => _groups;

  int get classCount =>
      _groups.fold(0, (count, group) => count + group.classNames.length);

  List<HomeListEntry> get entries => _entries;

  String? css(String className) => tailwind.css(className);

  void toggle(String groupName) {
    if (!_toggled.remove(groupName)) _toggled.add(groupName);
    _rebuildEntries();
    notifyListeners();
  }

  /// Puts [candidate] in the search field.
  void select(String candidate) {
    searchController.value = TextEditingValue(
      text: candidate,
      selection: TextSelection.collapsed(offset: candidate.length),
    );
  }

  void _onSearchChanged() {
    final query = searchController.text.trim();
    if (query == _query) return;
    _query = query;
    final filter = splitVariants(query).utility;
    if (filter != _filter) {
      _filter = filter;
      _groups = UtilityGroup.filter(_allGroups, filter);
      // `bg-red-500/50` isn't in the list, but `bg-red-500` is.
      final slash = filter.lastIndexOf('/');
      if (_groups.isEmpty && slash > 0) {
        _groups = UtilityGroup.filter(_allGroups, filter.substring(0, slash));
      }
      _toggled.clear();
      _rebuildEntries();
    }
    notifyListeners();
  }

  void _rebuildEntries() {
    final expandedByDefault = _filter.isNotEmpty;
    _entries = [
      for (final group in _groups)
        if (expandedByDefault != _toggled.contains(group.name)) ...[
          GroupHeaderEntry(group, expanded: true),
          for (final name in group.classNames) ClassEntry(name),
        ] else
          GroupHeaderEntry(group, expanded: false),
    ];
  }

  @override
  void dispose() {
    searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}
