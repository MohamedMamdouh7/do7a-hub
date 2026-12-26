import 'package:material_ui/material_ui.dart';
import 'core/data/hub_store.dart';
import 'core/data/saf_sync_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/finance_screen.dart';
import 'screens/habits_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_modules.dart';
import 'screens/tasks_screen.dart';
import 'widgets/common.dart';
import 'widgets/pin_lock.dart';
import 'widgets/search_and_review.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = HubStore();
  await store.init();
  // Silently read latest summaries from linked Do7aHubSync folder (0 KB data).
  await store.syncFromSafFolder();
  runApp(Do7aHubApp(store: store));
}

class Do7aHubApp extends StatefulWidget {
  const Do7aHubApp({super.key, required this.store});
  final HubStore store;

  @override
  State<Do7aHubApp> createState() => _Do7aHubAppState();
}

class _Do7aHubAppState extends State<Do7aHubApp> with WidgetsBindingObserver {
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.syncFromSafFolder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final showLock = store.hasPin && !_unlocked;
        return MaterialApp(
          title: 'Do7a Hub',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(store.themeMode),
          locale: store.isAr ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: showLock
              ? PinLockScreen(
                  store: store,
                  onUnlocked: () => setState(() => _unlocked = true),
                )
              : HubShell(store: store),
        );
      },
    );
  }
}

class HubShell extends StatefulWidget {
  const HubShell({super.key, required this.store});
  final HubStore store;

  @override
  State<HubShell> createState() => _HubShellState();
}

class _HubShellState extends State<HubShell> with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.syncHomeWidget();
      _handleShortcutAction();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleShortcutAction();
    }
  }

  Future<void> _handleShortcutAction() async {
    final action = await SafSyncService.consumeInitialShortcut();
    if (!mounted || action == null || action.isEmpty) return;
    switch (action) {
      case 'search':
        showGlobalSearchSheet(
          context,
          widget.store,
          onNavigate: (i) => setState(() => _selectedIndex = i),
        );
      case 'tasks':
        setState(() => _selectedIndex = 1);
      case 'learning':
        setState(() => _selectedIndex = 4);
      case 'sync':
        final res = await widget.store.syncFromSafFolder();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.store.tr(
                'محدث: ${res.updated} • بدون تغيير: ${res.unchanged}',
                'Updated: ${res.updated} • unchanged: ${res.unchanged}',
              )),
            ),
          );
        }
    }
  }

  void _openTimer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => FocusTimerSheet(
        initialMinutes: widget.store.focusMinutes,
        isAr: widget.store.isAr,
      ),
    );
  }

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();
  void _openSettings() => setState(() => _selectedIndex = 8);

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final p = context.palette;

    final modules = [
      (icon: Icons.dashboard_rounded, label: store.tr('اليومي', 'My Day')),
      (icon: Icons.check_circle_outline_rounded, label: store.tr('المهام', 'Tasks')),
      (icon: Icons.track_changes_rounded, label: store.tr('العادات', 'Habits')),
      (icon: Icons.account_balance_wallet_rounded, label: store.tr('المالية', 'Finance')),
      (icon: Icons.school_rounded, label: store.tr('التعلم', 'Learning')),
      (icon: Icons.description_outlined, label: store.tr('المعرفة', 'Notes')),
      (icon: Icons.home_rounded, label: store.tr('المنزل', 'Home')),
      (icon: Icons.calendar_month_rounded, label: store.tr('التقويم', 'Calendar')),
      (icon: Icons.settings_rounded, label: store.tr('الإعدادات', 'Settings')),
    ];

    final page = switch (_selectedIndex) {
      0 => HomeScreen(
          store: store,
          onNavigateIndex: (i) => setState(() => _selectedIndex = i),
          onOpenTimer: _openTimer,
          onOpenMenu: _openMenu,
        ),
      1 => TasksScreen(store: store, onOpenMenu: _openMenu),
      2 => HabitsScreen(store: store, onOpenMenu: _openMenu, onOpenSettings: _openSettings),
      3 => FinanceScreen(store: store, onOpenMenu: _openMenu, onOpenSettings: _openSettings),
      4 => LearningScreen(store: store, onOpenMenu: _openMenu),
      5 => KnowledgeScreen(store: store, onOpenMenu: _openMenu),
      6 => HomeMgmtScreen(store: store, onOpenMenu: _openMenu),
      7 => CalendarScreen(store: store, onOpenMenu: _openMenu),
      _ => SettingsScreen(store: store, onOpenMenu: _openMenu),
    };

    final wide = MediaQuery.of(context).size.width >= 900;

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
      key: _scaffoldKey,
      extendBody: !wide,
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: p.headerBg,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(28)),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: p.tealAccent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Text('D7', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF04261F))),
                          ),
                          const SizedBox(width: 12),
                          Text('Do7a Hub', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary)),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        itemCount: modules.length,
                        itemBuilder: (ctx, i) {
                          final m = modules[i];
                          final active = _selectedIndex == i;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ListTile(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              selected: active,
                              selectedTileColor: p.tealAccent.withValues(alpha: 0.14),
                              leading: Icon(m.icon, color: active ? p.tealAccent : p.textSecondary),
                              title: Text(
                                m.label,
                                style: TextStyle(
                                  color: active ? p.tealAccent : p.textPrimary,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              onTap: () {
                                setState(() => _selectedIndex = i);
                                Navigator.pop(ctx);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  backgroundColor: p.headerBg,
                  extended: MediaQuery.of(context).size.width >= 1150,
                  indicatorColor: p.tealAccent.withValues(alpha: 0.16),
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  destinations: modules
                      .map((m) => NavigationRailDestination(icon: Icon(m.icon), label: Text(m.label)))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: page),
              ],
            )
          : page,
      bottomNavigationBar: wide
          ? null
          : _CurvyFloatingNavBar(
              items: modules.take(5).toList(),
              selectedIndex: _selectedIndex < 5 ? _selectedIndex : -1,
              onSelect: (i) => setState(() => _selectedIndex = i),
            ),
      ),
    );
  }
}

/// Curvy floating pill bottom navigation bar matching modern finance app aesthetics.
class _CurvyFloatingNavBar extends StatelessWidget {
  const _CurvyFloatingNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<({IconData icon, String label})> items;
  final int selectedIndex;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: p.navBarBg.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: p.divider, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.isLight ? 0.10 : 0.42),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final it = items[i];
              final active = i == selectedIndex;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: active ? p.tealAccent.withValues(alpha: 0.16) : Colors.transparent,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          it.icon,
                          size: 21,
                          color: active ? p.tealAccent : p.textMuted,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          it.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                            color: active ? p.tealAccent : p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
