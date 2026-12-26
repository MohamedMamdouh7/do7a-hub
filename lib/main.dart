import 'package:material_ui/material_ui.dart';
import 'core/data/hub_store.dart';
import 'core/theme/app_theme.dart';
import 'screens/finance_screen.dart';
import 'screens/habits_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_modules.dart';
import 'screens/tasks_screen.dart';
import 'widgets/common.dart';
import 'widgets/pin_lock.dart';
import 'widgets/quick_add_sheet.dart';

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
      // Auto-refresh cached summaries whenever returning to Do7a Hub.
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

class _HubShellState extends State<HubShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  void _openTimer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => FocusTimerSheet(
        initialMinutes: widget.store.focusMinutes,
        isAr: widget.store.isAr,
      ),
    );
  }

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();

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
      2 => HabitsScreen(store: store, onOpenMenu: _openMenu),
      3 => FinanceScreen(store: store, onOpenMenu: _openMenu),
      4 => LearningScreen(store: store, onOpenMenu: _openMenu),
      5 => KnowledgeScreen(store: store, onOpenMenu: _openMenu),
      6 => HomeMgmtScreen(store: store, onOpenMenu: _openMenu),
      7 => CalendarScreen(store: store, onOpenMenu: _openMenu),
      _ => SettingsScreen(store: store, onOpenMenu: _openMenu),
    };

    final wide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      key: _scaffoldKey,
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => showGlobalQuickAdd(context, store),
              icon: const Icon(Icons.add_rounded),
              label: Text(store.tr('إضافة سريعة', 'Quick Add')),
            )
          : null,
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: p.headerBg,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: p.tealAccent,
                              borderRadius: BorderRadius.circular(12),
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
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: modules.length,
                        itemBuilder: (ctx, i) {
                          final m = modules[i];
                          final active = _selectedIndex == i;
                          return ListTile(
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
          : NavigationBar(
              selectedIndex: _selectedIndex < 5 ? _selectedIndex : 0,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: [
                NavigationDestination(icon: Icon(modules[0].icon), label: modules[0].label),
                NavigationDestination(icon: Icon(modules[1].icon), label: modules[1].label),
                NavigationDestination(icon: Icon(modules[2].icon), label: modules[2].label),
                NavigationDestination(icon: Icon(modules[3].icon), label: modules[3].label),
                NavigationDestination(icon: Icon(modules[4].icon), label: modules[4].label),
              ],
            ),
    );
  }
}
