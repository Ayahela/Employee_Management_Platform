import 'package:flutter/widgets.dart';

/// Index of the tab that is on screen.
final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

/// Bumped when data changed (for example after a check-in).
final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

/// Reloads a tab from the database when it is opened or when data changes.
mixin TabReload<T extends StatefulWidget> on State<T> {
  int get tabIndex;
  Future<void> reload();

  late final Listenable _sources = Listenable.merge([currentTab, dataVersion]);

  void _changed() {
    if (currentTab.value == tabIndex) reload();
  }

  @override
  void initState() {
    super.initState();
    _sources.addListener(_changed);
    reload();
  }

  @override
  void dispose() {
    _sources.removeListener(_changed);
    super.dispose();
  }
}
