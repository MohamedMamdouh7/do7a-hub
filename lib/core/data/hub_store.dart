import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/goals_models.dart';
import '../models/hub_summaries.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/finance_engine.dart';
import '../utils/goals_progress_engine.dart';
import '../utils/money.dart';
import '../utils/progress_stats.dart';
import 'external_bridge.dart';
import 'saf_sync_service.dart';

class HubStore extends ChangeNotifier {
  static const _storageKey = 'do7a_hub_state_v1';
  static const _uuid = Uuid();

  bool _loaded = false;
  bool get loaded => _loaded;

  // Settings
  AppThemeMode themeMode = AppThemeMode.darkBlue;
  bool isAr = true;
  String currency = 'EGP';
  bool privacyMode = false;
  int focusMinutes = 25;
  String deviceId = 'android-local';
  String? lastBackupAt;
  String? pinHash; // SHA-256 salted hash for optional 4-digit app lock
  bool remindersEnabled = false;
  int reminderHour = 20;
  int reminderMinute = 0;
  String? driveAccountEmail;
  String? lastSyncAt;
  String syncFolderName = 'Do7aHubSync';
  bool safFolderLinked = false;

  // Connected Apps Hub (Golden Hybrid v1 one-way summary caches — works offline!)
  MyFinanceSummary? myFinanceSummary;
  Habits360Summary? habits360Summary;
  CardMemoSummary? cardMemoSummary;
  Do7aKnowledgeSummary? do7aKnowledgeSummary;
  List<HubDailySnapshot> snapshots = [];

  // Home customization toggles
  bool showHomeMetrics = true;
  bool showHomeWeeklyChart = true;
  bool showHomeTodayTasks = true;
  bool showHomePinnedNotes = true;
  bool showHomeConnectedApps = true;
  bool showHomeLifePulse = true;
  bool showHomeDailyBrief = true;
  bool showHomeSmartInsights = true;

  // Sibling app package names for quick Launch App button
  String financeAppPkg = 'com.do7a.finance';
  String habitsAppPkg = 'com.personal.habittracker.my_habit_tracker';
  String cardMemoAppPkg = 'com.do7a.cardmemo';
  String knowledgeAppPkg = 'com.do7a.knowledge';

  // Collections (including tombstoned records for sync compatibility)
  List<TaskRecord> _tasks = [];
  List<GoalRecord> _goals = [];
  List<HabitRecord> _habits = [];
  List<HabitLogRecord> _habitLogs = [];
  List<WorkoutRecord> _workouts = [];
  List<SubjectRecord> _subjects = [];
  List<StudySessionRecord> _studySessions = [];
  List<FlashcardRecord> _flashcards = [];
  List<TransactionRecord> _transactions = [];
  List<RecurringFinanceRuleRecord> _recurringRules = [];
  List<RecurringOverrideRecord> _recurringOverrides = [];
  List<BillRecord> _bills = [];
  List<SavingsGoalRecord> _savingsGoals = [];
  List<NoteRecord> _notes = [];
  List<PlantRecord> _plants = [];
  List<MaintenanceRecord> _maintenance = [];
  List<ShoppingItemRecord> _shoppingItems = [];
  List<CalendarEventRecord> _events = [];
  List<SyncOperation> syncOps = [];

  // Goals Module v2 collections
  List<LifeAreaRecord> lifeAreas = [];
  List<ProjectRecord> _projects = [];
  List<ProgressLogRecord> progressLogs = [];
  List<GoalRelationRecord> goalRelations = [];
  List<ReviewRecord> reviews = [];
  List<JournalEntryRecord> _journalEntries = [];
  List<GoalTemplateRecord> goalTemplates = [];
  List<VisionBoardItem> visionItems = [];
  List<GoalHistoryEvent> goalHistory = [];

  // Active (non-deleted) getters
  List<TaskRecord> get tasks => _tasks.where((e) => e.deletedAt == null).toList();
  List<GoalRecord> get goals => _goals.where((e) => e.deletedAt == null).toList();
  List<ProjectRecord> get projects => _projects.where((e) => e.deletedAt == null).toList();
  List<JournalEntryRecord> get journalEntries => _journalEntries.where((e) => e.deletedAt == null).toList();
  List<LifeAreaRecord> get activeLifeAreas =>
      (lifeAreas.where((a) => !a.archived).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));
  List<HabitRecord> get habits => _habits.where((e) => e.deletedAt == null).toList();
  List<HabitLogRecord> get habitLogs => _habitLogs.where((e) => e.deletedAt == null).toList();
  List<WorkoutRecord> get workouts => _workouts.where((e) => e.deletedAt == null).toList();
  List<SubjectRecord> get subjects => _subjects.where((e) => e.deletedAt == null).toList();
  List<StudySessionRecord> get studySessions => _studySessions.where((e) => e.deletedAt == null).toList();
  List<FlashcardRecord> get flashcards => _flashcards.where((e) => e.deletedAt == null).toList();
  List<TransactionRecord> get transactions => _transactions.where((e) => e.deletedAt == null).toList();
  List<RecurringFinanceRuleRecord> get recurringRules => _recurringRules.where((e) => e.deletedAt == null).toList();
  List<RecurringOverrideRecord> get recurringOverrides =>
      _recurringOverrides.where((e) => e.deletedAt == null).toList();
  List<BillRecord> get bills => _bills.where((e) => e.deletedAt == null).toList();
  List<SavingsGoalRecord> get savingsGoals => _savingsGoals.where((e) => e.deletedAt == null).toList();
  List<NoteRecord> get notes => _notes.where((e) => e.deletedAt == null).toList();
  List<PlantRecord> get plants => _plants.where((e) => e.deletedAt == null).toList();
  List<MaintenanceRecord> get maintenance => _maintenance.where((e) => e.deletedAt == null).toList();
  List<ShoppingItemRecord> get shoppingItems => _shoppingItems.where((e) => e.deletedAt == null).toList();
  List<CalendarEventRecord> get events => _events.where((e) => e.deletedAt == null).toList();

  bool get isEmptyData =>
      tasks.isEmpty && habits.isEmpty && transactions.isEmpty && subjects.isEmpty && notes.isEmpty;

  String tr(String ar, String en) => isAr ? ar : en;

  String _now() => DateTime.now().toIso8601String();

  void _logOp(String table, String recordId, String action, int version) {
    syncOps.add(SyncOperation(
      opId: _uuid.v4(),
      table: table,
      recordId: recordId,
      action: action,
      version: version,
      deviceId: deviceId,
      timestamp: _now(),
    ));
    if (syncOps.length > 500) {
      syncOps = syncOps.sublist(syncOps.length - 500);
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        deviceId = _uuid.v4().substring(0, 8);
      }
    } else {
      deviceId = _uuid.v4().substring(0, 8);
    }
    _ensureGoalsDefaults();
    _loaded = true;
    notifyListeners();
  }

  void _ensureGoalsDefaults() {
    if (lifeAreas.isEmpty) {
      lifeAreas = LifeAreaRecord.defaults();
    }
    if (goalTemplates.isEmpty) {
      goalTemplates = GoalTemplateRecord.defaults();
    }
  }

  Future<void> _persist() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toBackupJson()));
    syncHomeWidget();
  }

  /// Pushes live summary numbers to the Android Home Screen Widget (no-op on web/unsupported).
  void syncHomeWidget() {
    if (!SafSyncService.isSupported) return;
    try {
      final stats = ProgressStats.compute(
        tasks: tasks,
        habitLogs: habitLogs,
        sessions: studySessions,
        workouts: workouts,
        totalHabits: habits.length,
        isAr: isAr,
      );
      final localFin = FinanceEngine.computeMonthSummary(
        DateUtil.currentMonthISO(),
        transactions,
        recurringRules,
        recurringOverrides,
      );
      final extFin = myFinanceSummary;
      final extHab = habits360Summary;
      final netMinor = extFin?.netBalanceMinor ?? localFin.netBalanceMinor;
      final netCurrency = extFin?.currency ?? currency;
      final now = DateTime.now();
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');

      SafSyncService.updateHomeWidget(
        title: 'Do7a Hub',
        streakDays: extHab?.bestStreak ?? stats.streakDays,
        todayPct: extHab?.completionPct ?? stats.todayScorePct,
        netBalance: Money.formatMinor(netMinor, currency: netCurrency, privacyHidden: privacyMode),
        updatedLabel: '$hh:$mm',
      );
    } catch (_) {}
  }

  Map<String, dynamic> toBackupJson() => {
        'schemaVersion': 1,
        'app': 'do7a_hub',
        'exportedAt': _now(),
        'deviceId': deviceId,
        'settings': {
          'themeMode': themeMode.name,
          'isAr': isAr,
          'currency': currency,
          'privacyMode': privacyMode,
          'focusMinutes': focusMinutes,
          'lastBackupAt': lastBackupAt,
          'pinHash': pinHash,
          'remindersEnabled': remindersEnabled,
          'reminderHour': reminderHour,
          'reminderMinute': reminderMinute,
          'driveAccountEmail': driveAccountEmail,
          'lastSyncAt': lastSyncAt,
          'syncFolderName': syncFolderName,
          'showHomeMetrics': showHomeMetrics,
          'showHomeWeeklyChart': showHomeWeeklyChart,
          'showHomeTodayTasks': showHomeTodayTasks,
          'showHomePinnedNotes': showHomePinnedNotes,
          'showHomeConnectedApps': showHomeConnectedApps,
          'showHomeLifePulse': showHomeLifePulse,
          'showHomeDailyBrief': showHomeDailyBrief,
          'showHomeSmartInsights': showHomeSmartInsights,
          'financeAppPkg': financeAppPkg,
          'habitsAppPkg': habitsAppPkg,
          'cardMemoAppPkg': cardMemoAppPkg,
          'knowledgeAppPkg': knowledgeAppPkg,
        },
        'externalSummaries': {
          'my_finance': myFinanceSummary?.toJson(),
          'habits360': habits360Summary?.toJson(),
          'cardmemo': cardMemoSummary?.toJson(),
          'do7a_knowledge': do7aKnowledgeSummary?.toJson(),
        },
        'snapshots': snapshots.map((e) => e.toJson()).toList(),
        'data': {
          'tasks': _tasks.map((e) => e.toJson()).toList(),
          'goals': _goals.map((e) => e.toJson()).toList(),
          'habits': _habits.map((e) => e.toJson()).toList(),
          'habitLogs': _habitLogs.map((e) => e.toJson()).toList(),
          'workouts': _workouts.map((e) => e.toJson()).toList(),
          'subjects': _subjects.map((e) => e.toJson()).toList(),
          'studySessions': _studySessions.map((e) => e.toJson()).toList(),
          'flashcards': _flashcards.map((e) => e.toJson()).toList(),
          'transactions': _transactions.map((e) => e.toJson()).toList(),
          'recurringRules': _recurringRules.map((e) => e.toJson()).toList(),
          'recurringOverrides': _recurringOverrides.map((e) => e.toJson()).toList(),
          'bills': _bills.map((e) => e.toJson()).toList(),
          'savingsGoals': _savingsGoals.map((e) => e.toJson()).toList(),
          'notes': _notes.map((e) => e.toJson()).toList(),
          'plants': _plants.map((e) => e.toJson()).toList(),
          'maintenance': _maintenance.map((e) => e.toJson()).toList(),
          'shoppingItems': _shoppingItems.map((e) => e.toJson()).toList(),
          'events': _events.map((e) => e.toJson()).toList(),
          'lifeAreas': lifeAreas.map((e) => e.toJson()).toList(),
          'projects': _projects.map((e) => e.toJson()).toList(),
          'progressLogs': progressLogs.map((e) => e.toJson()).toList(),
          'goalRelations': goalRelations.map((e) => e.toJson()).toList(),
          'reviews': reviews.map((e) => e.toJson()).toList(),
          'journalEntries': _journalEntries.map((e) => e.toJson()).toList(),
          'goalTemplates': goalTemplates.map((e) => e.toJson()).toList(),
          'visionItems': visionItems.map((e) => e.toJson()).toList(),
          'goalHistory': goalHistory.map((e) => e.toJson()).toList(),
        },
        'syncOps': syncOps.map((e) => e.toJson()).toList(),
      };

  void _applyJson(Map<String, dynamic> map) {
    deviceId = map['deviceId'] as String? ?? deviceId;
    final s = map['settings'] as Map<String, dynamic>?;
    if (s != null) {
      themeMode = AppThemeMode.fromKey(s['themeMode'] as String?);
      isAr = s['isAr'] as bool? ?? true;
      currency = s['currency'] as String? ?? 'EGP';
      privacyMode = s['privacyMode'] as bool? ?? false;
      focusMinutes = s['focusMinutes'] as int? ?? 25;
      lastBackupAt = s['lastBackupAt'] as String?;
      pinHash = s['pinHash'] as String?;
      remindersEnabled = s['remindersEnabled'] as bool? ?? false;
      reminderHour = s['reminderHour'] as int? ?? 20;
      reminderMinute = s['reminderMinute'] as int? ?? 0;
      driveAccountEmail = s['driveAccountEmail'] as String?;
      lastSyncAt = s['lastSyncAt'] as String?;
      syncFolderName = s['syncFolderName'] as String? ?? 'Do7aHubSync';
      showHomeMetrics = s['showHomeMetrics'] as bool? ?? true;
      showHomeWeeklyChart = s['showHomeWeeklyChart'] as bool? ?? true;
      showHomeTodayTasks = s['showHomeTodayTasks'] as bool? ?? true;
      showHomePinnedNotes = s['showHomePinnedNotes'] as bool? ?? true;
      showHomeConnectedApps = s['showHomeConnectedApps'] as bool? ?? true;
      showHomeLifePulse = s['showHomeLifePulse'] as bool? ?? true;
      showHomeDailyBrief = s['showHomeDailyBrief'] as bool? ?? true;
      showHomeSmartInsights = s['showHomeSmartInsights'] as bool? ?? true;
      financeAppPkg = s['financeAppPkg'] as String? ?? 'com.do7a.finance';
      habitsAppPkg = s['habitsAppPkg'] as String? ?? 'com.personal.habittracker.my_habit_tracker';
      cardMemoAppPkg = s['cardMemoAppPkg'] as String? ?? 'com.do7a.cardmemo';
      knowledgeAppPkg = s['knowledgeAppPkg'] as String? ?? 'com.do7a.knowledge';
    }
    snapshots = (map['snapshots'] as List<dynamic>? ?? [])
        .map((e) => HubDailySnapshot.fromJson(e as Map<String, dynamic>))
        .toList();
    final ext = map['externalSummaries'] as Map<String, dynamic>?;
    if (ext != null) {
      if (ext['my_finance'] is Map<String, dynamic>) {
        myFinanceSummary = MyFinanceSummary.fromJson(ext['my_finance'] as Map<String, dynamic>);
      }
      if (ext['habits360'] is Map<String, dynamic>) {
        habits360Summary = Habits360Summary.fromJson(ext['habits360'] as Map<String, dynamic>);
      }
      if (ext['cardmemo'] is Map<String, dynamic>) {
        cardMemoSummary = CardMemoSummary.fromJson(ext['cardmemo'] as Map<String, dynamic>);
      }
      if (ext['do7a_knowledge'] is Map<String, dynamic>) {
        do7aKnowledgeSummary = Do7aKnowledgeSummary.fromJson(ext['do7a_knowledge'] as Map<String, dynamic>);
      }
    }
    final d = map['data'] as Map<String, dynamic>? ?? {};
    List<T> parse<T>(String k, T Function(Map<String, dynamic>) fn) =>
        (d[k] as List<dynamic>? ?? []).map((e) => fn(e as Map<String, dynamic>)).toList();

    _tasks = parse('tasks', TaskRecord.fromJson);
    _goals = parse('goals', GoalRecord.fromJson);
    _habits = parse('habits', HabitRecord.fromJson);
    _habitLogs = parse('habitLogs', HabitLogRecord.fromJson);
    _workouts = parse('workouts', WorkoutRecord.fromJson);
    _subjects = parse('subjects', SubjectRecord.fromJson);
    _studySessions = parse('studySessions', StudySessionRecord.fromJson);
    _flashcards = parse('flashcards', FlashcardRecord.fromJson);
    _transactions = parse('transactions', TransactionRecord.fromJson);
    _recurringRules = parse('recurringRules', RecurringFinanceRuleRecord.fromJson);
    _recurringOverrides = parse('recurringOverrides', RecurringOverrideRecord.fromJson);
    _bills = parse('bills', BillRecord.fromJson);
    _savingsGoals = parse('savingsGoals', SavingsGoalRecord.fromJson);
    _notes = parse('notes', NoteRecord.fromJson);
    _plants = parse('plants', PlantRecord.fromJson);
    _maintenance = parse('maintenance', MaintenanceRecord.fromJson);
    _shoppingItems = parse('shoppingItems', ShoppingItemRecord.fromJson);
    _events = parse('events', CalendarEventRecord.fromJson);
    lifeAreas = parse('lifeAreas', LifeAreaRecord.fromJson);
    _projects = parse('projects', ProjectRecord.fromJson);
    progressLogs = parse('progressLogs', ProgressLogRecord.fromJson);
    goalRelations = parse('goalRelations', GoalRelationRecord.fromJson);
    reviews = parse('reviews', ReviewRecord.fromJson);
    _journalEntries = parse('journalEntries', JournalEntryRecord.fromJson);
    goalTemplates = parse('goalTemplates', GoalTemplateRecord.fromJson);
    visionItems = parse('visionItems', VisionBoardItem.fromJson);
    goalHistory = parse('goalHistory', GoalHistoryEvent.fromJson);
    _ensureGoalsDefaults();
    syncOps = (map['syncOps'] as List<dynamic>? ?? [])
        .map((e) => SyncOperation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> exportBackupString() async {
    lastBackupAt = _now();
    await _persist();
    return const JsonEncoder.withIndent('  ').convert(toBackupJson());
  }

  Future<bool> importBackupString(String jsonStr) async {
    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      if (decoded['app'] != 'do7a_hub' || decoded['data'] is! Map) {
        return false;
      }
      _applyJson(decoded);
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Settings ----
  Future<void> setTheme(AppThemeMode mode) async {
    themeMode = mode;
    await _persist();
  }

  Future<void> toggleLanguage() async {
    isAr = !isAr;
    await _persist();
  }

  Future<void> setCurrency(String value) async {
    currency = value;
    await _persist();
  }

  Future<void> togglePrivacy() async {
    privacyMode = !privacyMode;
    await _persist();
  }

  Future<void> setFocusMinutes(int mins) async {
    focusMinutes = mins;
    await _persist();
  }

  // ---- Tasks ----
  Future<void> addTask({
    required String title,
    String notes = '',
    String priority = 'medium',
    String dueDate = '',
    String category = 'Personal',
    String recurrence = 'none',
  }) async {
    final now = _now();
    final t = TaskRecord(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes.trim(),
      priority: priority,
      dueDate: dueDate.isEmpty ? DateUtil.todayISO() : dueDate,
      category: category,
      recurrence: recurrence,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _tasks.insert(0, t);
    _logOp('tasks', t.id, 'upsert', t.version);
    await _persist();
  }

  Future<void> toggleTask(String id) async {
    final idx = _tasks.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _tasks[idx];
    final nextDone = !old.completed;
    final updated = old.copyWith(
      completed: nextDone,
      completedAt: nextDone ? _now() : null,
      clearCompletedAt: !nextDone,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _tasks[idx] = updated;
    if (updated.goalId != null && updated.goalId!.isNotEmpty) {
      _recomputeParents(updated.goalId);
    }
    _logOp('tasks', updated.id, 'upsert', updated.version);
    await _persist();
  }

  Future<void> deleteTask(String id) async {
    final idx = _tasks.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _tasks[idx];
    final updated = old.copyWith(deletedAt: _now(), updatedAt: _now(), version: old.version + 1);
    _tasks[idx] = updated;
    _logOp('tasks', updated.id, 'delete', updated.version);
    await _persist();
  }

  // ---- Goals ----
  Future<void> addGoal({required String title, String category = 'Career', String targetDate = ''}) async {
    final now = _now();
    final g = GoalRecord(
      id: _uuid.v4(),
      title: title.trim(),
      category: category,
      targetDate: targetDate,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _goals.insert(0, g);
    _logOp('goals', g.id, 'upsert', g.version);
    await _persist();
  }

  Future<void> updateGoalProgress(String id, int progress) async {
    final idx = _goals.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _goals[idx];
    final updated = old.copyWith(progress: progress.clamp(0, 100), updatedAt: _now(), version: old.version + 1);
    _goals[idx] = updated;
    _logOp('goals', updated.id, 'upsert', updated.version);
    await _persist();
  }

  Future<void> updateGoal({
    required String id,
    String? title,
    String? category,
    String? targetDate,
    int? progress,
  }) async {
    final idx = _goals.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _goals[idx];
    final updated = old.copyWith(
      title: title?.trim().isNotEmpty == true ? title!.trim() : old.title,
      category: category ?? old.category,
      targetDate: targetDate ?? old.targetDate,
      progress: progress != null ? progress.clamp(0, 100) : old.progress,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _goals[idx] = updated;
    _logOp('goals', updated.id, 'upsert', updated.version);
    await _persist();
  }

  Future<void> deleteGoal(String id) async {
    final idx = _goals.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _goals[idx];
    final now = _now();
    final updated = old.copyWith(deletedAt: now, updatedAt: now, version: old.version + 1);
    _goals[idx] = updated;
    _logOp('goals', updated.id, 'delete', updated.version);
    await _persist();
  }

  Future<void> addGoalMilestone(String goalId, String title) async {
    final idx = _goals.indexWhere((e) => e.id == goalId);
    if (idx < 0 || title.trim().isEmpty) return;
    final old = _goals[idx];
    final next = [...old.milestones, MilestoneItem(id: _uuid.v4(), title: title.trim(), done: false)];
    final doneCount = next.where((m) => m.done).length;
    final pct = ((doneCount / next.length) * 100).round();
    final updated = old.copyWith(milestones: next, progress: pct, updatedAt: _now(), version: old.version + 1);
    _goals[idx] = updated;
    _logOp('goals', updated.id, 'upsert', updated.version);
    await _persist();
  }

  Future<void> toggleGoalMilestone(String goalId, String milestoneId) async {
    final idx = _goals.indexWhere((e) => e.id == goalId);
    if (idx < 0) return;
    final old = _goals[idx];
    final next = old.milestones
        .map((m) => m.id == milestoneId ? MilestoneItem(id: m.id, title: m.title, done: !m.done) : m)
        .toList();
    final doneCount = next.where((m) => m.done).length;
    final pct = next.isEmpty ? old.progress : ((doneCount / next.length) * 100).round();
    final updated = old.copyWith(milestones: next, progress: pct, updatedAt: _now(), version: old.version + 1);
    _goals[idx] = updated;
    _logOp('goals', updated.id, 'upsert', updated.version);
    await _persist();
  }

  // ---- Habits & Workouts ----
  Future<void> addHabit({required String title, String category = 'Health', int targetPerWeek = 7}) async {
    final now = _now();
    final h = HabitRecord(
      id: _uuid.v4(),
      title: title.trim(),
      category: category,
      targetPerWeek: targetPerWeek,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _habits.add(h);
    _logOp('habits', h.id, 'upsert', h.version);
    await _persist();
  }

  HabitLogRecord? habitLogFor(String habitId, String date) {
    for (final l in _habitLogs) {
      if (l.deletedAt == null && l.habitId == habitId && l.date == date) return l;
    }
    return null;
  }

  Future<void> setHabitStatus(String habitId, String date, String status) async {
    final idx = _habitLogs.indexWhere((l) => l.deletedAt == null && l.habitId == habitId && l.date == date);
    final now = _now();
    if (idx >= 0) {
      final old = _habitLogs[idx];
      if (old.status == status) {
        // Toggle off (tombstone)
        _habitLogs[idx] = HabitLogRecord(
          id: old.id,
          habitId: old.habitId,
          date: old.date,
          status: old.status,
          createdAt: old.createdAt,
          updatedAt: now,
          deletedAt: now,
          version: old.version + 1,
          deviceId: deviceId,
        );
        _logOp('habitLogs', old.id, 'delete', old.version + 1);
      } else {
        _habitLogs[idx] = HabitLogRecord(
          id: old.id,
          habitId: old.habitId,
          date: old.date,
          status: status,
          createdAt: old.createdAt,
          updatedAt: now,
          version: old.version + 1,
          deviceId: deviceId,
        );
        _logOp('habitLogs', old.id, 'upsert', old.version + 1);
      }
    } else {
      final log = HabitLogRecord(
        id: _uuid.v4(),
        habitId: habitId,
        date: date,
        status: status,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      );
      _habitLogs.add(log);
      _logOp('habitLogs', log.id, 'upsert', log.version);
    }
    await _persist();
  }

  int habitStreak(String habitId) {
    final today = DateUtil.todayISO();
    var streak = 0;
    var cursor = today;
    for (var i = 0; i < 365; i++) {
      final log = habitLogFor(habitId, cursor);
      if (log != null && (log.status == 'done' || log.status == 'skip')) {
        if (log.status == 'done') streak++;
        cursor = DateUtil.addDaysISO(cursor, -1);
      } else if (i == 0) {
        cursor = DateUtil.addDaysISO(cursor, -1);
      } else {
        break;
      }
    }
    return streak;
  }

  Future<void> addWorkout({required String title, required int durationMinutes, String notes = ''}) async {
    final now = _now();
    final w = WorkoutRecord(
      id: _uuid.v4(),
      title: title.trim(),
      date: DateUtil.todayISO(),
      durationMinutes: durationMinutes,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _workouts.insert(0, w);
    _logOp('workouts', w.id, 'upsert', w.version);
    await _persist();
  }

  // ---- Finance ----
  Future<void> addTransaction({
    required String type,
    required int amountMinor,
    required String title,
    required String category,
    String date = '',
    String notes = '',
  }) async {
    final now = _now();
    final tx = TransactionRecord(
      id: _uuid.v4(),
      type: type,
      amountMinor: amountMinor,
      currency: currency,
      category: category,
      title: title.trim(),
      date: date.isEmpty ? DateUtil.todayISO() : date,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _transactions.insert(0, tx);
    _logOp('transactions', tx.id, 'upsert', tx.version);
    await _persist();
  }

  Future<void> addRecurringRule({
    required String type,
    required String title,
    required int amountMinor,
    required String category,
    required String effectiveFromMonth,
    int dayOfMonth = 1,
  }) async {
    final now = _now();
    final id = _uuid.v4();
    final r = RecurringFinanceRuleRecord(
      id: id,
      seriesId: id,
      title: title.trim(),
      type: type,
      amountMinor: amountMinor,
      currency: currency,
      category: category,
      dayOfMonth: dayOfMonth.clamp(1, 28),
      effectiveFromMonth: effectiveFromMonth,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _recurringRules.add(r);
    _logOp('recurringRules', r.id, 'upsert', r.version);
    await _persist();
  }

  Future<void> toggleRecurringPaid(String seriesId, String month) async {
    final idx = _recurringOverrides.indexWhere(
      (o) => o.deletedAt == null && o.seriesId == seriesId && o.month == month,
    );
    final now = _now();
    if (idx >= 0) {
      final old = _recurringOverrides[idx];
      _recurringOverrides[idx] = RecurringOverrideRecord(
        id: old.id,
        seriesId: old.seriesId,
        month: old.month,
        amountMinor: old.amountMinor,
        title: old.title,
        skipped: old.skipped,
        paid: !old.paid,
        notes: old.notes,
        createdAt: old.createdAt,
        updatedAt: now,
        version: old.version + 1,
        deviceId: deviceId,
      );
      _logOp('recurringOverrides', old.id, 'upsert', old.version + 1);
    } else {
      final ov = RecurringOverrideRecord(
        id: _uuid.v4(),
        seriesId: seriesId,
        month: month,
        paid: true,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      );
      _recurringOverrides.add(ov);
      _logOp('recurringOverrides', ov.id, 'upsert', ov.version);
    }
    await _persist();
  }

  Future<void> toggleBillPaid(String id) async {
    final idx = _bills.indexWhere((b) => b.id == id);
    if (idx < 0) return;
    final old = _bills[idx];
    final nextPaid = !old.paid;
    _bills[idx] = old.copyWith(
      paid: nextPaid,
      installmentsPaid: old.installmentsTotal > 0
          ? (nextPaid ? (old.installmentsPaid + 1).clamp(0, old.installmentsTotal) : old.installmentsPaid)
          : old.installmentsPaid,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('bills', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> addSavingsContribution(String id, int deltaMinor) async {
    final idx = _savingsGoals.indexWhere((g) => g.id == id);
    if (idx < 0) return;
    final old = _savingsGoals[idx];
    _savingsGoals[idx] = old.copyWith(
      savedMinor: (old.savedMinor + deltaMinor).clamp(0, old.targetMinor * 10),
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('savingsGoals', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> deleteTransaction(String id) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final old = _transactions[idx];
    _transactions[idx] = TransactionRecord(
      id: old.id,
      type: old.type,
      amountMinor: old.amountMinor,
      currency: old.currency,
      category: old.category,
      title: old.title,
      date: old.date,
      notes: old.notes,
      createdAt: old.createdAt,
      updatedAt: _now(),
      deletedAt: _now(),
      version: old.version + 1,
      deviceId: deviceId,
    );
    _logOp('transactions', old.id, 'delete', old.version + 1);
    await _persist();
  }

  // ---- Learning ----
  Future<void> addStudySession({required String subjectId, required String topic, required int minutes}) async {
    final now = _now();
    final s = StudySessionRecord(
      id: _uuid.v4(),
      subjectId: subjectId,
      topic: topic.trim(),
      date: DateUtil.todayISO(),
      durationMinutes: minutes,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _studySessions.insert(0, s);
    final sIdx = _subjects.indexWhere((sub) => sub.id == subjectId);
    if (sIdx >= 0) {
      final sub = _subjects[sIdx];
      _subjects[sIdx] = sub.copyWith(
        completedHours: sub.completedHours + (minutes / 60.0),
        updatedAt: now,
        version: sub.version + 1,
      );
    }
    _logOp('studySessions', s.id, 'upsert', s.version);
    await _persist();
  }

  Future<void> deleteStudySession(String id) async {
    final idx = _studySessions.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    final old = _studySessions[idx];
    final now = _now();
    final deleted = StudySessionRecord(
      id: old.id,
      subjectId: old.subjectId,
      topic: old.topic,
      date: old.date,
      durationMinutes: old.durationMinutes,
      notes: old.notes,
      createdAt: old.createdAt,
      updatedAt: now,
      deletedAt: now,
      version: old.version + 1,
      deviceId: deviceId,
    );
    _studySessions[idx] = deleted;
    final sIdx = _subjects.indexWhere((sub) => sub.id == old.subjectId);
    if (sIdx >= 0) {
      final sub = _subjects[sIdx];
      final nextHrs = (sub.completedHours - (old.durationMinutes / 60.0)).clamp(0.0, 9999.0);
      _subjects[sIdx] = sub.copyWith(completedHours: nextHrs, updatedAt: now, version: sub.version + 1);
    }
    _logOp('studySessions', deleted.id, 'delete', deleted.version);
    await _persist();
  }

  Future<void> addFlashcard({required String subjectId, required String front, required String back}) async {
    final now = _now();
    final c = FlashcardRecord(
      id: _uuid.v4(),
      subjectId: subjectId,
      front: front.trim(),
      back: back.trim(),
      nextReviewDate: DateUtil.todayISO(),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _flashcards.insert(0, c);
    _logOp('flashcards', c.id, 'upsert', c.version);
    await _persist();
  }

  /// SM-2 spaced repetition review (quality: 1=Again, 3=Hard, 4=Good, 5=Easy).
  Future<void> reviewFlashcard(String id, int quality) async {
    final idx = _flashcards.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final card = _flashcards[idx];
    var ef = card.easeFactor;
    var reps = card.repetitions;
    var interval = card.intervalDays;
    if (quality < 3) {
      reps = 0;
      interval = 1;
    } else {
      if (reps == 0) {
        interval = 1;
      } else if (reps == 1) {
        interval = 6;
      } else {
        interval = (interval * ef).round().clamp(1, 365);
      }
      reps++;
    }
    ef = (ef + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02))).clamp(1.3, 3.0);
    _flashcards[idx] = card.copyWith(
      easeFactor: ef,
      repetitions: reps,
      intervalDays: interval,
      nextReviewDate: DateUtil.addDaysISO(DateUtil.todayISO(), interval),
      updatedAt: _now(),
      version: card.version + 1,
    );
    _logOp('flashcards', card.id, 'upsert', card.version + 1);
    await _persist();
  }

  // ---- Knowledge Vault ----
  Future<void> addNote({required String title, required String content, String folder = 'General'}) async {
    final now = _now();
    final n = NoteRecord(
      id: _uuid.v4(),
      title: title.trim(),
      content: content.trim(),
      folder: folder,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _notes.insert(0, n);
    _logOp('notes', n.id, 'upsert', n.version);
    await _persist();
  }

  Future<void> toggleNotePin(String id) async {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    final old = _notes[idx];
    _notes[idx] = old.copyWith(
      pinnedToDashboard: !old.pinnedToDashboard,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('notes', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> toggleNoteFav(String id) async {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    final old = _notes[idx];
    _notes[idx] = old.copyWith(
      favorite: !old.favorite,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('notes', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> deleteNote(String id) async {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    final old = _notes[idx];
    _notes[idx] = old.copyWith(deletedAt: _now(), updatedAt: _now(), version: old.version + 1);
    _logOp('notes', old.id, 'delete', old.version + 1);
    await _persist();
  }

  // ---- Home Management ----
  Future<void> waterPlantToday(String id) async {
    final idx = _plants.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    final old = _plants[idx];
    _plants[idx] = old.copyWith(
      lastWateredDate: DateUtil.todayISO(),
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('plants', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> addShoppingItem(String name, {String quantity = '1', String category = 'Groceries'}) async {
    final now = _now();
    final item = ShoppingItemRecord(
      id: _uuid.v4(),
      name: name.trim(),
      quantity: quantity.trim().isEmpty ? '1' : quantity.trim(),
      category: category,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _shoppingItems.insert(0, item);
    _logOp('shoppingItems', item.id, 'upsert', item.version);
    await _persist();
  }

  Future<void> toggleShoppingItem(String id) async {
    final idx = _shoppingItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final old = _shoppingItems[idx];
    _shoppingItems[idx] = old.copyWith(checked: !old.checked, updatedAt: _now(), version: old.version + 1);
    _logOp('shoppingItems', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  Future<void> toggleMaintenanceDone(String id) async {
    final idx = _maintenance.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final old = _maintenance[idx];
    _maintenance[idx] = old.copyWith(
      status: old.status == 'done' ? 'scheduled' : 'done',
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logOp('maintenance', old.id, 'upsert', old.version + 1);
    await _persist();
  }

  // ---- Calendar ----
  Future<void> addEvent({required String title, required String date, String time = '', String category = 'Personal'}) async {
    final now = _now();
    final e = CalendarEventRecord(
      id: _uuid.v4(),
      title: title.trim(),
      date: date,
      time: time,
      category: category,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _events.add(e);
    _logOp('events', e.id, 'upsert', e.version);
    await _persist();
  }

  // ---- Sample Data & Clear ----
  Future<void> loadSampleData() async {
    final now = _now();
    final today = DateUtil.todayISO();
    final month = DateUtil.currentMonthISO();

    final g1 = GoalRecord(
      id: _uuid.v4(),
      title: tr('إتقان مسار Telecom Core و 5G Security', 'Complete Telecom Core & 5G Security Track'),
      category: 'Career',
      targetDate: DateUtil.addDaysISO(today, 90),
      progress: 42,
      milestones: [
        MilestoneItem(id: 'm1', title: 'EPC & 5GC architecture', done: true),
        MilestoneItem(id: 'm2', title: 'Diameter & SIP security labs', done: false),
      ],
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _goals.add(g1);

    _tasks.addAll([
      TaskRecord(
        id: _uuid.v4(),
        title: tr('مراجعة نسخة احتياطية لـ Do7a Hub', 'Back up Do7a Hub archive'),
        priority: 'high',
        dueDate: today,
        category: 'Personal',
        recurrence: 'weekly',
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      TaskRecord(
        id: _uuid.v4(),
        title: tr('مراجعة فصل فهارس SQL', 'Review SQL indexing chapter'),
        priority: 'medium',
        dueDate: today,
        category: 'Learning',
        goalId: g1.id,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      TaskRecord(
        id: _uuid.v4(),
        title: tr('سداد فاتورة الإنترنت المنزلي', 'Pay monthly fiber internet bill'),
        priority: 'urgent',
        dueDate: DateUtil.addDaysISO(today, 2),
        category: 'Finance',
        recurrence: 'monthly',
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    final h1 = HabitRecord(
      id: _uuid.v4(),
      title: tr('شرب ماء صباحاً (500 مل)', 'Morning hydration (500 ml)'),
      category: 'Health',
      targetPerWeek: 7,
      reminderTime: '08:00',
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final h2 = HabitRecord(
      id: _uuid.v4(),
      title: tr('مذاكرة مركزة (45 دقيقة)', 'Focused study (45 min)'),
      category: 'Learning',
      targetPerWeek: 5,
      reminderTime: '20:00',
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final h3 = HabitRecord(
      id: _uuid.v4(),
      title: tr('قراءة 20 دقيقة', 'Read 20 minutes'),
      category: 'Personal',
      targetPerWeek: 6,
      reminderTime: '22:00',
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _habits.addAll([h1, h2, h3]);

    for (var i = 0; i < 4; i++) {
      _habitLogs.add(HabitLogRecord(
        id: _uuid.v4(),
        habitId: h1.id,
        date: DateUtil.addDaysISO(today, -i),
        status: 'done',
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ));
    }
    _habitLogs.add(HabitLogRecord(
      id: _uuid.v4(),
      habitId: h2.id,
      date: DateUtil.addDaysISO(today, -1),
      status: 'done',
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    _workouts.add(WorkoutRecord(
      id: _uuid.v4(),
      title: tr('تمرين علوي - قوة', 'Upper Body Strength'),
      date: DateUtil.addDaysISO(today, -1),
      durationMinutes: 45,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    final sub1 = SubjectRecord(
      id: _uuid.v4(),
      name: 'Telecom Core & RAN',
      nameAr: 'الاتصالات Core و RAN',
      category: 'telecom',
      courseName: '4G LTE / 5G SA',
      targetHours: 50,
      completedHours: 22,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final sub2 = SubjectRecord(
      id: _uuid.v4(),
      name: 'Telecom Security',
      nameAr: 'أمن الاتصالات',
      category: 'security',
      courseName: 'Signaling & Diameter',
      targetHours: 35,
      completedHours: 9,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final sub3 = SubjectRecord(
      id: _uuid.v4(),
      name: 'Python Automation',
      nameAr: 'أتمتة بايثون',
      category: 'python',
      courseName: 'CLI & Log Parsers',
      targetHours: 40,
      completedHours: 18,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final sub4 = SubjectRecord(
      id: _uuid.v4(),
      name: 'Linux & CLI',
      nameAr: 'لينكس وسطر الأوامر',
      category: 'linux',
      courseName: 'systemd & tcpdump',
      targetHours: 25,
      completedHours: 14,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _subjects.addAll([sub1, sub2, sub3, sub4]);

    _studySessions.add(StudySessionRecord(
      id: _uuid.v4(),
      subjectId: sub1.id,
      topic: '5G Service-Based Architecture (SBA)',
      date: DateUtil.addDaysISO(today, -1),
      durationMinutes: 60,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    _flashcards.addAll([
      FlashcardRecord(
        id: _uuid.v4(),
        subjectId: sub2.id,
        front: 'What does SEPP protect in 5G roaming?',
        back: 'Security Edge Protection Proxy encrypts and integrity-protects inter-PLMN HTTP/2 signaling.',
        nextReviewDate: today,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      FlashcardRecord(
        id: _uuid.v4(),
        subjectId: sub1.id,
        front: 'Which 5GC NF replaces MME for mobility?',
        back: 'AMF (Access and Mobility Management Function).',
        nextReviewDate: today,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    // Finance (integer piastres!)
    final salaryId = _uuid.v4();
    final rentId = _uuid.v4();
    _recurringRules.addAll([
      RecurringFinanceRuleRecord(
        id: salaryId,
        seriesId: salaryId,
        title: tr('الراتب الشهري', 'Monthly Salary'),
        type: 'income',
        amountMinor: 2500000, // 25,000.00 EGP
        currency: currency,
        category: 'Salary',
        dayOfMonth: 1,
        effectiveFromMonth: month,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      RecurringFinanceRuleRecord(
        id: rentId,
        seriesId: rentId,
        title: tr('إيجار السكن', 'Apartment Rent'),
        type: 'expense',
        amountMinor: 650000, // 6,500.00 EGP
        currency: currency,
        category: 'Housing',
        dayOfMonth: 5,
        effectiveFromMonth: month,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _transactions.addAll([
      TransactionRecord(
        id: _uuid.v4(),
        type: 'expense',
        amountMinor: 125000,
        currency: currency,
        category: 'Groceries',
        title: tr('مشتريات السوبرماركت', 'Supermarket groceries'),
        date: today,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      TransactionRecord(
        id: _uuid.v4(),
        type: 'expense',
        amountMinor: 42000,
        currency: currency,
        category: 'Transport',
        title: tr('مواصلات ووقود', 'Fuel & transit'),
        date: DateUtil.addDaysISO(today, -1),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      TransactionRecord(
        id: _uuid.v4(),
        type: 'income',
        amountMinor: 350000,
        currency: currency,
        category: 'Freelance',
        title: tr('استشارة تقنية', 'Technical consulting'),
        date: DateUtil.addDaysISO(today, -3),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _bills.addAll([
      BillRecord(
        id: _uuid.v4(),
        title: tr('إنترنت فايبر', 'Fiber Internet'),
        kind: 'bill',
        amountMinor: 45000,
        currency: currency,
        dueDate: DateUtil.addDaysISO(today, 2),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      BillRecord(
        id: _uuid.v4(),
        title: tr('قسط لابتوب', 'Laptop Installment'),
        kind: 'installment',
        amountMinor: 180000,
        currency: currency,
        dueDate: DateUtil.addDaysISO(today, 10),
        installmentsTotal: 12,
        installmentsPaid: 5,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _savingsGoals.add(SavingsGoalRecord(
      id: _uuid.v4(),
      title: tr('صندوق الطوارئ', 'Emergency Fund'),
      targetMinor: 10000000, // 100,000 EGP
      savedMinor: 3850000, // 38,500 EGP
      currency: currency,
      targetDate: DateUtil.addDaysISO(today, 180),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    _notes.addAll([
      NoteRecord(
        id: _uuid.v4(),
        title: tr('ملاحظات أمان 5G', '5G Signaling Hardening Notes'),
        content: 'Check SEPP TLS termination, JSON schema validation on SBI, and rate limiting on AMF/SMF.',
        folder: 'Telecom',
        favorite: true,
        pinnedToDashboard: true,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      NoteRecord(
        id: _uuid.v4(),
        title: tr('أفكار تطوير Do7a Hub', 'Do7a Hub Roadmap Ideas'),
        content: '1. Android APK first\n2. Consistent signing keystore\n3. Google Drive appDataFolder sync\n4. Flutter Web build',
        folder: 'Personal',
        pinnedToDashboard: true,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _plants.addAll([
      PlantRecord(
        id: _uuid.v4(),
        name: tr('نعناع البلكونة', 'Balcony Mint'),
        species: 'Mentha',
        location: 'Balcony',
        wateringIntervalDays: 2,
        lastWateredDate: DateUtil.addDaysISO(today, -3),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      PlantRecord(
        id: _uuid.v4(),
        name: tr('صبار ألوفيرا', 'Aloe Vera'),
        species: 'Succulent',
        location: 'Living Room',
        wateringIntervalDays: 10,
        lastWateredDate: DateUtil.addDaysISO(today, -4),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _maintenance.add(MaintenanceRecord(
      id: _uuid.v4(),
      title: tr('تنظيف فلتر التكييف', 'Clean AC filter'),
      appliance: 'AC',
      dueDate: DateUtil.addDaysISO(today, 5),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    _shoppingItems.addAll([
      ShoppingItemRecord(
        id: _uuid.v4(),
        name: tr('قهوة عربية', 'Arabic Coffee'),
        quantity: '250g',
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
      ShoppingItemRecord(
        id: _uuid.v4(),
        name: tr('شوفان', 'Oats'),
        quantity: '1 kg',
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ),
    ]);

    _events.add(CalendarEventRecord(
      id: _uuid.v4(),
      title: tr('جلسة مراجعة أسبوعية', 'Weekly Planning Review'),
      date: today,
      time: '19:00',
      category: 'Personal',
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    ));

    await _persist();
  }

  Future<void> clearAllData() async {
    _tasks = [];
    _goals = [];
    _habits = [];
    _habitLogs = [];
    _workouts = [];
    _subjects = [];
    _studySessions = [];
    _flashcards = [];
    _transactions = [];
    _recurringRules = [];
    _recurringOverrides = [];
    _bills = [];
    _savingsGoals = [];
    _notes = [];
    _plants = [];
    _maintenance = [];
    _shoppingItems = [];
    _events = [];
    _projects = [];
    progressLogs = [];
    goalRelations = [];
    reviews = [];
    _journalEntries = [];
    visionItems = [];
    goalHistory = [];
    lifeAreas = LifeAreaRecord.defaults();
    goalTemplates = GoalTemplateRecord.defaults();
    syncOps = [];
    await _persist();
  }

  // ---- PIN App Lock ----
  String _hashPin(String pin) => sha256.convert(utf8.encode('do7a_hub_salt_v1:$pin')).toString();

  bool get hasPin => pinHash != null && pinHash!.isNotEmpty;

  bool verifyPin(String pin) => hasPin && _hashPin(pin) == pinHash;

  Future<void> setPin(String pin) async {
    pinHash = _hashPin(pin);
    await _persist();
  }

  Future<void> clearPin() async {
    pinHash = null;
    await _persist();
  }

  // ---- Daily Reminders ----
  Future<void> setReminders({required bool enabled, int? hour, int? minute}) async {
    remindersEnabled = enabled;
    if (hour != null) reminderHour = hour.clamp(0, 23);
    if (minute != null) reminderMinute = minute.clamp(0, 59);
    await _persist();
  }

  // ---- Effective-dated Fixed Recurring Rule Edits ----
  /// Overrides a fixed monthly rule for ONE specific month without affecting any other month.
  Future<void> editRecurringThisMonth({
    required String seriesId,
    required String month,
    required String newTitle,
    required int newAmountMinor,
  }) async {
    final idx = _recurringOverrides.indexWhere(
      (o) => o.deletedAt == null && o.seriesId == seriesId && o.month == month,
    );
    final now = _now();
    if (idx >= 0) {
      final old = _recurringOverrides[idx];
      _recurringOverrides[idx] = RecurringOverrideRecord(
        id: old.id,
        seriesId: old.seriesId,
        month: old.month,
        amountMinor: newAmountMinor,
        title: newTitle.trim(),
        skipped: old.skipped,
        paid: old.paid,
        notes: old.notes,
        createdAt: old.createdAt,
        updatedAt: now,
        version: old.version + 1,
        deviceId: deviceId,
      );
      _logOp('recurringOverrides', old.id, 'upsert', old.version + 1);
    } else {
      final ov = RecurringOverrideRecord(
        id: _uuid.v4(),
        seriesId: seriesId,
        month: month,
        amountMinor: newAmountMinor,
        title: newTitle.trim(),
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      );
      _recurringOverrides.add(ov);
      _logOp('recurringOverrides', ov.id, 'upsert', ov.version);
    }
    await _persist();
  }

  /// Splits a recurring rule so past months keep their historical value and `fromMonth` onward uses the new value.
  Future<void> editRecurringFromMonthForward({
    required String ruleId,
    required String fromMonth,
    required String newTitle,
    required int newAmountMinor,
  }) async {
    final idx = _recurringRules.indexWhere((r) => r.id == ruleId);
    if (idx < 0) return;
    final old = _recurringRules[idx];
    final now = _now();
    if (old.effectiveFromMonth.compareTo(fromMonth) >= 0) {
      _recurringRules[idx] = RecurringFinanceRuleRecord(
        id: old.id,
        seriesId: old.seriesId,
        title: newTitle.trim(),
        type: old.type,
        amountMinor: newAmountMinor,
        currency: old.currency,
        category: old.category,
        dayOfMonth: old.dayOfMonth,
        effectiveFromMonth: old.effectiveFromMonth,
        endMonth: old.endMonth,
        notes: old.notes,
        createdAt: old.createdAt,
        updatedAt: now,
        version: old.version + 1,
        deviceId: deviceId,
      );
      _logOp('recurringRules', old.id, 'upsert', old.version + 1);
    } else {
      final prevMonth = DateUtil.addMonthsISO(fromMonth, -1);
      _recurringRules[idx] = old.copyWith(
        endMonth: prevMonth,
        updatedAt: now,
        version: old.version + 1,
      );
      _logOp('recurringRules', old.id, 'upsert', old.version + 1);
      final rev = RecurringFinanceRuleRecord(
        id: _uuid.v4(),
        seriesId: old.seriesId,
        title: newTitle.trim(),
        type: old.type,
        amountMinor: newAmountMinor,
        currency: old.currency,
        category: old.category,
        dayOfMonth: old.dayOfMonth,
        effectiveFromMonth: fromMonth,
        endMonth: old.endMonth,
        notes: old.notes,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      );
      _recurringRules.add(rev);
      _logOp('recurringRules', rev.id, 'upsert', rev.version);
    }
    await _persist();
  }

  // ---- Additional Full CRUD Helpers ----
  Future<void> addBill({
    required String title,
    required int amountMinor,
    required String dueDate,
    String kind = 'bill',
    int installmentsTotal = 0,
  }) async {
    final now = _now();
    final b = BillRecord(
      id: _uuid.v4(),
      title: title.trim(),
      kind: kind,
      amountMinor: amountMinor,
      currency: currency,
      dueDate: dueDate,
      installmentsTotal: installmentsTotal,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _bills.add(b);
    _logOp('bills', b.id, 'upsert', b.version);
    await _persist();
  }

  Future<void> addSavingsGoal({
    required String title,
    required int targetMinor,
    int savedMinor = 0,
  }) async {
    final now = _now();
    final g = SavingsGoalRecord(
      id: _uuid.v4(),
      title: title.trim(),
      targetMinor: targetMinor,
      savedMinor: savedMinor,
      currency: currency,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _savingsGoals.add(g);
    _logOp('savingsGoals', g.id, 'upsert', g.version);
    await _persist();
  }

  Future<void> addSubject({
    required String name,
    String courseName = '',
    double targetHours = 20,
  }) async {
    final now = _now();
    final safeTarget = targetHours > 0 ? targetHours : 1.0;
    final s = SubjectRecord(
      id: _uuid.v4(),
      name: name.trim(),
      nameAr: name.trim(),
      courseName: courseName.trim(),
      targetHours: safeTarget,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _subjects.add(s);
    _logOp('subjects', s.id, 'upsert', s.version);
    await _persist();
  }

  Future<void> updateSubject({
    required String id,
    String? name,
    String? courseName,
    double? targetHours,
    double? completedHours,
  }) async {
    final idx = _subjects.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final prev = _subjects[idx];
    final nextName = name?.trim().isNotEmpty == true ? name!.trim() : prev.name;
    final nextTarget = targetHours != null ? (targetHours > 0 ? targetHours : 1.0) : prev.targetHours;
    final nextCompleted = completedHours != null ? (completedHours >= 0 ? completedHours : 0.0) : prev.completedHours;
    final updated = prev.copyWith(
      name: nextName,
      nameAr: nextName,
      courseName: courseName?.trim() ?? prev.courseName,
      targetHours: nextTarget,
      completedHours: nextCompleted,
      updatedAt: _now(),
      version: prev.version + 1,
    );
    _subjects[idx] = updated;
    _logOp('subjects', updated.id, 'upsert', updated.version);
    await _persist();
  }

  Future<void> deleteSubject(String id) async {
    final idx = _subjects.indexWhere((s) => s.id == id);
    if (idx == -1) return;
    final prev = _subjects[idx];
    final now = _now();
    final deleted = prev.copyWith(
      deletedAt: now,
      updatedAt: now,
      version: prev.version + 1,
    );
    _subjects[idx] = deleted;
    _logOp('subjects', deleted.id, 'delete', deleted.version);
    await _persist();
  }

  Future<void> addPlant({
    required String name,
    int wateringIntervalDays = 3,
    String location = 'Home',
  }) async {
    final now = _now();
    final p = PlantRecord(
      id: _uuid.v4(),
      name: name.trim(),
      location: location,
      wateringIntervalDays: wateringIntervalDays.clamp(1, 90),
      lastWateredDate: DateUtil.todayISO(),
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _plants.add(p);
    _logOp('plants', p.id, 'upsert', p.version);
    await _persist();
  }

  Future<void> addMaintenance({
    required String title,
    required String appliance,
    required String dueDate,
  }) async {
    final now = _now();
    final m = MaintenanceRecord(
      id: _uuid.v4(),
      title: title.trim(),
      appliance: appliance.trim(),
      dueDate: dueDate,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _maintenance.add(m);
    _logOp('maintenance', m.id, 'upsert', m.version);
    await _persist();
  }

  // ---- External App Bridge (Habit360-Personal & Do7a Finance) ----
  Future<ImportResult> importHabit360Json(String rawJson) async {
    final parsed = ExternalAppBridge.parseHabit360Backup(rawJson, deviceId);
    if (parsed.error != null) return ImportResult(error: parsed.error);

    var hCount = 0;
    for (final h in parsed.habits) {
      if (!_habits.any((x) => x.id == h.id)) {
        _habits.add(h);
        _logOp('habits', h.id, 'upsert', h.version);
        hCount++;
      }
    }
    var lCount = 0;
    for (final l in parsed.logs) {
      if (!_habitLogs.any((x) => x.id == l.id)) {
        _habitLogs.add(l);
        _logOp('habitLogs', l.id, 'upsert', l.version);
        lCount++;
      }
    }
    var tCount = 0;
    for (final t in parsed.tasks) {
      if (!_tasks.any((x) => x.id == t.id)) {
        _tasks.add(t);
        _logOp('tasks', t.id, 'upsert', t.version);
        tCount++;
      }
    }
    await _persist();
    return ImportResult(habitsAdded: hCount, habitLogsAdded: lCount, tasksAdded: tCount);
  }

  Future<ImportResult> importFinanceData(String raw) async {
    final parsed = ExternalAppBridge.parseFinanceImport(
      raw,
      currency: currency,
      deviceId: deviceId,
    );
    if (parsed.error != null) return ImportResult(error: parsed.error);
    var count = 0;
    for (final tx in parsed.transactions) {
      if (!_transactions.any((x) => x.id == tx.id)) {
        _transactions.insert(0, tx);
        _logOp('transactions', tx.id, 'upsert', tx.version);
        count++;
      }
    }
    await _persist();
    return ImportResult(transactionsAdded: count);
  }

  String exportFinanceCsv() => ExternalAppBridge.toFinanceCsv(transactions);

  String exportSyncOplogJson() => const JsonEncoder.withIndent('  ').convert({
        'file': 'do7a_hub_oplog_v1.json',
        'schemaVersion': 1,
        'deviceId': deviceId,
        'generatedAt': _now(),
        'operations': syncOps.map((e) => e.toJson()).toList(),
      });

  Future<void> setDriveAccount(String? email) async {
    driveAccountEmail = email;
    if (email != null) lastSyncAt = _now();
    await _persist();
  }

  // ---- Connected Apps Hub (Golden Hybrid v1 — Hash Deduplicated + Offline Cached) ----
  Future<SummaryApplyResult> applyExternalSummaryJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return const SummaryApplyResult(status: 'invalid', message: 'Expected JSON object.');
      }
      final app = (decoded['app'] ?? '').toString().toLowerCase().trim();
      if (app == 'my_finance') {
        final s = MyFinanceSummary.fromJson(decoded);
        if (myFinanceSummary != null && myFinanceSummary!.hash == s.hash) {
          return const SummaryApplyResult(status: 'unchanged', app: 'my_finance');
        }
        myFinanceSummary = s;
        _recordSnapshot(DateUtil.todayISO(), financeNetMinor: s.netBalanceMinor);
        lastSyncAt = _now();
        await _persist();
        return const SummaryApplyResult(status: 'updated', app: 'my_finance');
      } else if (app == 'habits360') {
        final s = Habits360Summary.fromJson(decoded);
        if (habits360Summary != null && habits360Summary!.hash == s.hash) {
          return const SummaryApplyResult(status: 'unchanged', app: 'habits360');
        }
        habits360Summary = s;
        _recordSnapshot(s.date.isNotEmpty ? s.date : DateUtil.todayISO(), habitsCompletionPct: s.completionPct);
        lastSyncAt = _now();
        await _persist();
        return const SummaryApplyResult(status: 'updated', app: 'habits360');
      } else if (app == 'cardmemo') {
        final s = CardMemoSummary.fromJson(decoded);
        if (cardMemoSummary != null && cardMemoSummary!.hash == s.hash) {
          return const SummaryApplyResult(status: 'unchanged', app: 'cardmemo');
        }
        cardMemoSummary = s;
        _recordSnapshot(s.date.isNotEmpty ? s.date : DateUtil.todayISO(), cardMemoWords: s.wordsToday);
        lastSyncAt = _now();
        await _persist();
        return const SummaryApplyResult(status: 'updated', app: 'cardmemo');
      } else if (app == 'do7a_knowledge') {
        final s = Do7aKnowledgeSummary.fromJson(decoded);
        if (do7aKnowledgeSummary != null && do7aKnowledgeSummary!.hash == s.hash) {
          return const SummaryApplyResult(status: 'unchanged', app: 'do7a_knowledge');
        }
        do7aKnowledgeSummary = s;
        _recordSnapshot(s.date.isNotEmpty ? s.date : DateUtil.todayISO(), knowledgeNotes: s.totalNotes);
        lastSyncAt = _now();
        await _persist();
        return const SummaryApplyResult(status: 'updated', app: 'do7a_knowledge');
      }
      return SummaryApplyResult(status: 'invalid', message: 'Unknown app key: $app');
    } catch (e) {
      return SummaryApplyResult(status: 'invalid', message: 'Invalid JSON: $e');
    }
  }

  void _recordSnapshot(
    String date, {
    int? financeNetMinor,
    int? habitsCompletionPct,
    int? cardMemoWords,
    int? knowledgeNotes,
  }) {
    final idx = snapshots.indexWhere((s) => s.date == date);
    if (idx >= 0) {
      snapshots[idx] = snapshots[idx].copyWith(
        financeNetMinor: financeNetMinor,
        habitsCompletionPct: habitsCompletionPct,
        cardMemoWords: cardMemoWords,
        knowledgeNotes: knowledgeNotes,
      );
    } else {
      snapshots.add(HubDailySnapshot(
        date: date,
        financeNetMinor: financeNetMinor,
        habitsCompletionPct: habitsCompletionPct,
        cardMemoWords: cardMemoWords,
        knowledgeNotes: knowledgeNotes,
      ));
      snapshots.sort((a, b) => a.date.compareTo(b.date));
      if (snapshots.length > 30) {
        snapshots = snapshots.sublist(snapshots.length - 30);
      }
    }
  }

  Future<void> setHomeWidgetVisibility({
    bool? metrics,
    bool? weeklyChart,
    bool? todayTasks,
    bool? pinnedNotes,
    bool? connectedApps,
    bool? lifePulse,
    bool? dailyBrief,
    bool? smartInsights,
  }) async {
    if (metrics != null) showHomeMetrics = metrics;
    if (weeklyChart != null) showHomeWeeklyChart = weeklyChart;
    if (todayTasks != null) showHomeTodayTasks = todayTasks;
    if (pinnedNotes != null) showHomePinnedNotes = pinnedNotes;
    if (connectedApps != null) showHomeConnectedApps = connectedApps;
    if (lifePulse != null) showHomeLifePulse = lifePulse;
    if (dailyBrief != null) showHomeDailyBrief = dailyBrief;
    if (smartInsights != null) showHomeSmartInsights = smartInsights;
    await _persist();
  }

  Future<void> setSiblingPackage(String appKey, String pkg) async {
    final clean = pkg.trim();
    if (clean.isEmpty) return;
    if (appKey == 'my_finance') financeAppPkg = clean;
    if (appKey == 'habits360') habitsAppPkg = clean;
    if (appKey == 'cardmemo') cardMemoAppPkg = clean;
    if (appKey == 'do7a_knowledge') knowledgeAppPkg = clean;
    await _persist();
  }

  Future<bool> launchSiblingApp(String appKey) async {
    final (pkg, kw) = switch (appKey) {
      'my_finance' => (financeAppPkg, 'finance,my finance,do7a finance'),
      'habits360' => (habitsAppPkg, 'habit360,habit,my_habit_tracker'),
      'cardmemo' => (cardMemoAppPkg, 'cardmemo,card memo,lexisprint'),
      'do7a_knowledge' => (knowledgeAppPkg, 'do7a knowledge,knowledge,notes'),
      _ => ('', ''),
    };
    return SafSyncService.launchApp(pkg, keyword: kw);
  }

  Future<void> clearExternalSummary(String appKey) async {
    if (appKey == 'my_finance') myFinanceSummary = null;
    if (appKey == 'habits360') habits360Summary = null;
    if (appKey == 'cardmemo') cardMemoSummary = null;
    if (appKey == 'do7a_knowledge') do7aKnowledgeSummary = null;
    await _persist();
  }

  Future<void> loadSampleExternalSummaries() async {
    final now = _now();
    final today = DateUtil.todayISO();
    final month = DateUtil.currentMonthISO();
    myFinanceSummary = MyFinanceSummary.fromJson({
      'updatedAt': now,
      'month': month,
      'currency': currency,
      'incomeMinor': 2850000,
      'expenseMinor': 1245000,
      'netBalanceMinor': 1605000,
      'savingsRatePct': 56,
      'upcomingBillsCount': 2,
    });
    habits360Summary = Habits360Summary.fromJson({
      'updatedAt': now,
      'date': today,
      'totalHabits': 7,
      'doneToday': 5,
      'skippedToday': 1,
      'completionPct': 83,
      'bestStreak': 14,
    });
    cardMemoSummary = CardMemoSummary.fromJson({
      'updatedAt': now,
      'date': today,
      'wordsToday': 24,
      'videosToday': 2,
      'grammarToday': 1,
      'reviewMinutesToday': 35,
      'weeklyTotalItems': 142,
    });
    do7aKnowledgeSummary = Do7aKnowledgeSummary.fromJson({
      'updatedAt': now,
      'date': today,
      'totalNotes': 68,
      'notesToday': 3,
      'tracksCount': 6,
      'dueCards': 9,
      'studyMinutesToday': 45,
    });
    _recordSnapshot(
      today,
      financeNetMinor: 1605000,
      habitsCompletionPct: 83,
      cardMemoWords: 24,
      knowledgeNotes: 68,
    );
    lastSyncAt = now;
    await _persist();
  }

  Future<void> refreshSafFolderStatus() async {
    final saved = await SafSyncService.getSavedFolder();
    safFolderLinked = saved != null;
    if (saved != null) {
      syncFolderName = saved.name;
    }
    notifyListeners();
  }

  Future<({bool picked, int updated, int unchanged, int found})> pickSafFolderAndSync() async {
    final picked = await SafSyncService.pickFolder();
    if (picked == null) {
      return (picked: false, updated: 0, unchanged: 0, found: 0);
    }
    safFolderLinked = true;
    syncFolderName = picked.name;
    await _persist();
    final res = await syncFromSafFolder();
    return (picked: true, updated: res.updated, unchanged: res.unchanged, found: res.found);
  }

  Future<({int updated, int unchanged, int found})> syncFromSafFolder() async {
    final saved = await SafSyncService.getSavedFolder();
    if (saved == null) {
      safFolderLinked = false;
      return (updated: 0, unchanged: 0, found: 0);
    }
    safFolderLinked = true;
    syncFolderName = saved.name;
    final files = await SafSyncService.readSummaries();
    var updated = 0;
    var unchanged = 0;
    for (final entry in files.entries) {
      final res = await applyExternalSummaryJson(entry.value);
      if (res.status == 'updated') updated++;
      if (res.status == 'unchanged') unchanged++;
    }
    if (updated > 0) {
      await autoSyncLinkedGoals();
    }
    if (files.isNotEmpty) {
      notifyListeners();
    }
    return (updated: updated, unchanged: unchanged, found: files.length);
  }

  // =========================================================================
  // Goals Module v2 — Life Areas, Hierarchy, Metrics, Projects, Reviews, etc.
  // =========================================================================

  void _logGoalHistory(String goalId, String eventType, String summary) {
    goalHistory.insert(
      0,
      GoalHistoryEvent(
        id: _uuid.v4(),
        goalId: goalId,
        eventType: eventType,
        summary: summary,
        timestamp: _now(),
      ),
    );
    if (goalHistory.length > 500) {
      goalHistory = goalHistory.sublist(0, 500);
    }
  }

  void _logProgress(String entityType, String entityId, int prev, int next, {double? value, String note = ''}) {
    if (prev == next && value == null && note.isEmpty) return;
    progressLogs.insert(
      0,
      ProgressLogRecord(
        id: _uuid.v4(),
        entityType: entityType,
        entityId: entityId,
        previousProgress: prev,
        newProgress: next,
        valueSnapshot: value,
        note: note,
        createdAt: _now(),
      ),
    );
    if (progressLogs.length > 500) {
      progressLogs = progressLogs.sublist(0, 500);
    }
  }

  /// Resolves a LifeArea by ID, falling back to personal/first active area.
  LifeAreaRecord lifeAreaById(String? id) {
    _ensureGoalsDefaults();
    return lifeAreas.firstWhere(
      (a) => a.id == id,
      orElse: () => lifeAreas.first,
    );
  }

  Future<void> addLifeArea({
    required String name,
    String? nameAr,
    String description = '',
    String colorHex = '#2DD4BF',
    String iconKey = 'star',
  }) async {
    _ensureGoalsDefaults();
    final area = LifeAreaRecord(
      id: 'area_${_uuid.v4().substring(0, 8)}',
      name: name.trim(),
      nameAr: (nameAr?.trim().isNotEmpty == true ? nameAr!.trim() : name.trim()),
      description: description.trim(),
      colorHex: colorHex,
      iconKey: iconKey,
      sortOrder: lifeAreas.length,
    );
    lifeAreas.add(area);
    await _persist();
  }

  Future<void> updateLifeArea({
    required String id,
    String? name,
    String? nameAr,
    String? description,
    String? colorHex,
    String? iconKey,
    bool? archived,
  }) async {
    final idx = lifeAreas.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    lifeAreas[idx] = lifeAreas[idx].copyWith(
      name: name?.trim().isNotEmpty == true ? name!.trim() : null,
      nameAr: nameAr?.trim().isNotEmpty == true ? nameAr!.trim() : null,
      description: description,
      colorHex: colorHex,
      iconKey: iconKey,
      archived: archived,
    );
    await _persist();
  }

  Future<void> reorderLifeArea(String id, int delta) async {
    final sorted = [...lifeAreas]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final idx = sorted.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    final target = (idx + delta).clamp(0, sorted.length - 1);
    if (target == idx) return;
    final item = sorted.removeAt(idx);
    sorted.insert(target, item);
    for (var i = 0; i < sorted.length; i++) {
      sorted[i] = sorted[i].copyWith(sortOrder: i);
    }
    lifeAreas = sorted;
    await _persist();
  }

  /// Creates a rich v2 Goal with cycle safety and automatic history logging.
  Future<GoalRecord> addGoalAdvanced({
    required String title,
    String description = '',
    String? lifeAreaId,
    String? parentGoalId,
    GoalHierarchyLevel level = GoalHierarchyLevel.goal,
    GoalType type = GoalType.percentage,
    GoalStatus status = GoalStatus.active,
    String priority = 'medium',
    String startDate = '',
    String targetDate = '',
    double weight = 1,
    String notes = '',
    List<String> tags = const [],
    GoalMetricConfig metric = const GoalMetricConfig(),
    List<WeightedMilestone> weightedMilestones = const [],
    String? linkedModule,
  }) async {
    final now = _now();
    final safeArea = (lifeAreaId != null && lifeAreaId.isNotEmpty) ? lifeAreaId : 'area_personal';
    final areaName = lifeAreaById(safeArea).name;
    final id = _uuid.v4();
    final safeParent = (parentGoalId != null &&
            parentGoalId.isNotEmpty &&
            !GoalsProgressEngine.wouldCreateParentCycle(_goals, id, parentGoalId))
        ? parentGoalId
        : null;
    final g = GoalRecord(
      id: id,
      title: title.trim(),
      description: description.trim(),
      category: areaName,
      lifeAreaId: safeArea,
      parentGoalId: safeParent,
      level: level,
      type: type,
      status: status,
      priority: priority,
      startDate: startDate,
      targetDate: targetDate,
      weight: weight > 0 ? weight : 1,
      notes: notes.trim(),
      tags: tags,
      metric: metric,
      weightedMilestones: weightedMilestones,
      linkedModule: linkedModule,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    final computed = GoalsProgressEngine.computeGoalProgress(g, allGoals: [..._goals, g], allTasks: _tasks);
    final saved = g.copyWith(
      progress: computed,
      status: computed >= 100 ? GoalStatus.completed : status,
      completedAt: computed >= 100 ? now : null,
    );
    _goals.insert(0, saved);
    _logGoalHistory(saved.id, 'created', tr('تم إنشاء الهدف', 'Goal created'));
    _recomputeParents(saved.parentGoalId);
    _logOp('goals', saved.id, 'upsert', saved.version);
    await _persist();
    return saved;
  }

  /// Updates any property on a Goal with cycle guard, postpone tracking, and history log.
  Future<bool> updateGoalAdvanced({
    required String id,
    String? title,
    String? description,
    String? lifeAreaId,
    String? parentGoalId,
    bool clearParentGoalId = false,
    GoalHierarchyLevel? level,
    GoalType? type,
    GoalStatus? status,
    String? priority,
    String? startDate,
    String? targetDate,
    double? weight,
    String? notes,
    List<String>? tags,
    GoalMetricConfig? metric,
    int? manualProgress,
    String? linkedModule,
    bool clearLinkedModule = false,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx < 0) return false;
    final old = _goals[idx];
    if (!clearParentGoalId &&
        parentGoalId != null &&
        parentGoalId.isNotEmpty &&
        GoalsProgressEngine.wouldCreateParentCycle(_goals, id, parentGoalId)) {
      return false; // Prevent circular parent-child relationship
    }

    final now = _now();
    final nextPostpones = List<String>.from(old.postponeHistory);
    if (targetDate != null && targetDate.isNotEmpty && old.targetDate.isNotEmpty && targetDate.compareTo(old.targetDate) > 0) {
      nextPostpones.add('${old.targetDate} → $targetDate');
      _logGoalHistory(id, 'postpone', '${old.targetDate} → $targetDate');
    } else if (targetDate != null && targetDate != old.targetDate) {
      _logGoalHistory(id, 'deadline', targetDate.isEmpty ? tr('إزالة الموعد', 'Deadline cleared') : targetDate);
    }

    if (status != null && status != old.status) {
      _logGoalHistory(id, 'status', '${old.status.name} → ${status.name}');
    }
    if (priority != null && priority != old.priority) {
      _logGoalHistory(id, 'priority', '${old.priority} → $priority');
    }

    final nextArea = lifeAreaId ?? old.lifeAreaId;
    var updated = old.copyWith(
      title: title?.trim().isNotEmpty == true ? title!.trim() : old.title,
      description: description ?? old.description,
      lifeAreaId: nextArea,
      category: lifeAreaById(nextArea).name,
      parentGoalId: parentGoalId,
      clearParentGoalId: clearParentGoalId,
      level: level ?? old.level,
      type: type ?? old.type,
      status: status ?? old.status,
      priority: priority ?? old.priority,
      startDate: startDate ?? old.startDate,
      targetDate: targetDate ?? old.targetDate,
      weight: weight != null && weight > 0 ? weight : old.weight,
      notes: notes ?? old.notes,
      tags: tags ?? old.tags,
      metric: metric ?? old.metric,
      progress: manualProgress ?? old.progress,
      linkedModule: linkedModule,
      clearLinkedModule: clearLinkedModule,
      postponeHistory: nextPostpones,
      updatedAt: now,
      version: old.version + 1,
    );

    _goals[idx] = updated;
    final nextPct = GoalsProgressEngine.computeGoalProgress(updated, allGoals: _goals, allTasks: _tasks);
    final autoComplete = nextPct >= 100 && updated.status == GoalStatus.active;
    updated = updated.copyWith(
      progress: nextPct,
      status: autoComplete ? GoalStatus.completed : updated.status,
      completedAt: autoComplete ? now : updated.completedAt,
    );
    _goals[idx] = updated;

    if (nextPct != old.progress) {
      _logProgress('goal', id, old.progress, nextPct, value: updated.metric.currentValue);
      _logGoalHistory(id, autoComplete ? 'completed' : 'progress', '${old.progress}% → $nextPct%');
    }

    _recomputeParents(old.parentGoalId);
    if (updated.parentGoalId != old.parentGoalId) {
      _recomputeParents(updated.parentGoalId);
    }
    _logOp('goals', updated.id, 'upsert', updated.version);
    await _persist();
    return true;
  }

  /// Updates numeric/duration/frequency currentValue and logs progress history.
  Future<void> setGoalCurrentValue(String goalId, double newValue, {String note = ''}) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) return;
    final old = _goals[idx];
    final nextMetric = old.metric.copyWith(currentValue: newValue);
    await updateGoalAdvanced(id: goalId, metric: nextMetric);
    if (note.isNotEmpty) {
      _logGoalHistory(goalId, 'progress', note);
      await _persist();
    }
  }

  Future<void> archiveGoal(String id) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx < 0) return;
    final old = _goals[idx];
    final now = _now();
    _goals[idx] = old.copyWith(
      status: GoalStatus.archived,
      archivedAt: now,
      updatedAt: now,
      version: old.version + 1,
    );
    _logGoalHistory(id, 'archived', tr('تمت أرشفة الهدف', 'Goal archived'));
    _recomputeParents(old.parentGoalId);
    await _persist();
  }

  Future<void> restoreGoal(String id) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx < 0) return;
    final old = _goals[idx];
    final nextStatus = old.progress >= 100 ? GoalStatus.completed : GoalStatus.active;
    _goals[idx] = old.copyWith(
      status: nextStatus,
      clearArchivedAt: true,
      updatedAt: _now(),
      version: old.version + 1,
    );
    _logGoalHistory(id, 'status', tr('تمت استعادة الهدف', 'Goal restored'));
    _recomputeParents(old.parentGoalId);
    await _persist();
  }

  Future<void> addWeightedMilestone(
    String goalId, {
    required String title,
    String description = '',
    String deadline = '',
    double weight = 1,
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0 || title.trim().isEmpty) return;
    final old = _goals[idx];
    final next = [
      ...old.weightedMilestones,
      WeightedMilestone(
        id: _uuid.v4(),
        title: title.trim(),
        description: description.trim(),
        deadline: deadline.trim(),
        weight: weight > 0 ? weight : 1,
      ),
    ];
    final now = _now();
    var updated = old.copyWith(
      type: GoalType.milestone,
      weightedMilestones: next,
      updatedAt: now,
      version: old.version + 1,
    );
    _goals[idx] = updated;
    final nextPct = GoalsProgressEngine.computeGoalProgress(updated, allGoals: _goals, allTasks: _tasks);
    updated = updated.copyWith(progress: nextPct);
    _goals[idx] = updated;
    _logProgress('goal', goalId, old.progress, nextPct, note: title.trim());
    _recomputeParents(updated.parentGoalId);
    await _persist();
  }

  Future<void> toggleWeightedMilestone(String goalId, String milestoneId) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx < 0) return;
    final old = _goals[idx];
    final now = _now();
    final next = old.weightedMilestones
        .map((m) => m.id == milestoneId
            ? m.copyWith(done: !m.done, completedAt: !m.done ? now : null)
            : m)
        .toList();
    var updated = old.copyWith(
      weightedMilestones: next,
      updatedAt: now,
      version: old.version + 1,
    );
    _goals[idx] = updated;
    final nextPct = GoalsProgressEngine.computeGoalProgress(updated, allGoals: _goals, allTasks: _tasks);
    final doneNow = nextPct >= 100 && updated.status == GoalStatus.active;
    updated = updated.copyWith(
      progress: nextPct,
      status: doneNow ? GoalStatus.completed : updated.status,
      completedAt: doneNow ? now : updated.completedAt,
    );
    _goals[idx] = updated;
    _logProgress('goal', goalId, old.progress, nextPct);
    _recomputeParents(updated.parentGoalId);
    await _persist();
  }

  void _recomputeParents(String? parentId) {
    var cursor = parentId;
    final seen = <String>{};
    while (cursor != null && cursor.isNotEmpty && seen.add(cursor)) {
      final pIdx = _goals.indexWhere((g) => g.id == cursor);
      if (pIdx < 0) break;
      final pGoal = _goals[pIdx];
      final nextPct = GoalsProgressEngine.computeGoalProgress(pGoal, allGoals: _goals, allTasks: _tasks);
      if (nextPct != pGoal.progress) {
        _goals[pIdx] = pGoal.copyWith(progress: nextPct, updatedAt: _now());
      }
      cursor = pGoal.parentGoalId;
    }
  }

  // ---- Projects ----
  Future<void> addProject({
    required String title,
    String description = '',
    String? parentGoalId,
    String? lifeAreaId,
    String startDate = '',
    String endDate = '',
    String priority = 'medium',
  }) async {
    final now = _now();
    final pr = ProjectRecord(
      id: _uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      parentGoalId: parentGoalId,
      lifeAreaId: lifeAreaId ?? 'area_personal',
      startDate: startDate,
      endDate: endDate,
      priority: priority,
      createdAt: now,
      updatedAt: now,
    );
    _projects.insert(0, pr);
    await _persist();
  }

  Future<void> deleteProject(String id) async {
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    _projects[idx] = _projects[idx].copyWith(deletedAt: _now(), updatedAt: _now());
    await _persist();
  }

  Future<void> addProjectMilestone(String projectId, String title, {double weight = 1, String deadline = ''}) async {
    final idx = _projects.indexWhere((p) => p.id == projectId);
    if (idx < 0 || title.trim().isEmpty) return;
    final old = _projects[idx];
    final next = [
      ...old.milestones,
      WeightedMilestone(id: _uuid.v4(), title: title.trim(), weight: weight > 0 ? weight : 1, deadline: deadline),
    ];
    _projects[idx] = old.copyWith(milestones: next, updatedAt: _now());
    await _persist();
  }

  Future<void> toggleProjectMilestone(String projectId, String milestoneId) async {
    final idx = _projects.indexWhere((p) => p.id == projectId);
    if (idx < 0) return;
    final old = _projects[idx];
    final now = _now();
    final next = old.milestones
        .map((m) => m.id == milestoneId ? m.copyWith(done: !m.done, completedAt: !m.done ? now : null) : m)
        .toList();
    _projects[idx] = old.copyWith(milestones: next, updatedAt: now);
    await _persist();
  }

  // ---- Goal Dependencies (Cycle-Safe) ----
  Future<bool> addGoalDependency({required String sourceGoalId, required String dependsOnGoalId}) async {
    if (GoalsProgressEngine.wouldCreateDependencyCycle(goalRelations, sourceGoalId, dependsOnGoalId)) {
      return false;
    }
    final exists = goalRelations.any((r) => r.sourceId == sourceGoalId && r.targetId == dependsOnGoalId);
    if (exists) return true;
    goalRelations.add(
      GoalRelationRecord(
        id: _uuid.v4(),
        sourceId: sourceGoalId,
        targetId: dependsOnGoalId,
        createdAt: _now(),
      ),
    );
    await _persist();
    return true;
  }

  Future<void> removeGoalDependency(String relationId) async {
    goalRelations.removeWhere((r) => r.id == relationId);
    await _persist();
  }

  // ---- Reviews & Journal ----
  Future<void> saveReview({
    required String periodType,
    required String periodKey,
    String wins = '',
    String challenges = '',
    String lessons = '',
    String nextPriorities = '',
    String notes = '',
  }) async {
    reviews.insert(
      0,
      ReviewRecord(
        id: _uuid.v4(),
        periodType: periodType,
        periodKey: periodKey,
        wins: wins.trim(),
        challenges: challenges.trim(),
        lessons: lessons.trim(),
        nextPriorities: nextPriorities.trim(),
        notes: notes.trim(),
        createdAt: _now(),
      ),
    );
    await _persist();
  }

  Future<void> addJournalEntry({
    required String title,
    required String body,
    String? date,
    String? lifeAreaId,
    String? goalId,
    String? projectId,
  }) async {
    _journalEntries.insert(
      0,
      JournalEntryRecord(
        id: _uuid.v4(),
        date: date ?? DateUtil.todayISO(),
        title: title.trim(),
        body: body.trim(),
        lifeAreaId: lifeAreaId,
        goalId: goalId,
        projectId: projectId,
        createdAt: _now(),
      ),
    );
    await _persist();
  }

  Future<void> deleteJournalEntry(String id) async {
    final idx = _journalEntries.indexWhere((j) => j.id == id);
    if (idx < 0) return;
    final old = _journalEntries[idx];
    _journalEntries[idx] = JournalEntryRecord(
      id: old.id,
      date: old.date,
      title: old.title,
      body: old.body,
      lifeAreaId: old.lifeAreaId,
      goalId: old.goalId,
      projectId: old.projectId,
      createdAt: old.createdAt,
      deletedAt: _now(),
    );
    await _persist();
  }

  // ---- Goal Templates ----
  Future<void> addCustomTemplate({
    required String title,
    required String lifeAreaId,
    GoalType type = GoalType.numeric,
    double defaultTarget = 100,
    String unit = '%',
    List<String> defaultMilestones = const [],
  }) async {
    goalTemplates.add(
      GoalTemplateRecord(
        id: 'tpl_${_uuid.v4().substring(0, 8)}',
        title: title.trim(),
        titleAr: title.trim(),
        lifeAreaId: lifeAreaId,
        type: type,
        defaultTarget: defaultTarget,
        unit: unit,
        defaultMilestones: defaultMilestones,
        isCustom: true,
      ),
    );
    await _persist();
  }

  Future<GoalRecord> applyGoalTemplate(GoalTemplateRecord tpl) async {
    return addGoalAdvanced(
      title: tpl.displayTitle(isAr),
      description: tpl.description,
      lifeAreaId: tpl.lifeAreaId,
      type: tpl.type,
      metric: GoalMetricConfig(currentValue: 0, targetValue: tpl.defaultTarget, unit: tpl.unit),
      weightedMilestones: tpl.defaultMilestones
          .map((t) => WeightedMilestone(id: _uuid.v4(), title: t, weight: 1))
          .toList(),
    );
  }

  // ---- Vision Board ----
  Future<void> addVisionItem({
    required String title,
    String caption = '',
    String colorHex = '#2DD4BF',
    String? linkedGoalId,
  }) async {
    visionItems.insert(
      0,
      VisionBoardItem(
        id: _uuid.v4(),
        title: title.trim(),
        caption: caption.trim(),
        colorHex: colorHex,
        linkedGoalId: linkedGoalId,
        createdAt: _now(),
      ),
    );
    await _persist();
  }

  Future<void> deleteVisionItem(String id) async {
    visionItems.removeWhere((v) => v.id == id);
    await _persist();
  }

  /// Links a task directly to a goal or project.
  Future<void> addGoalTask({
    required String goalId,
    required String title,
    String dueDate = '',
    String priority = 'medium',
  }) async {
    final now = _now();
    final t = TaskRecord(
      id: _uuid.v4(),
      title: title.trim(),
      priority: priority,
      dueDate: dueDate.isEmpty ? DateUtil.todayISO() : dueDate,
      category: 'Goal',
      goalId: goalId,
      createdAt: now,
      updatedAt: now,
      deviceId: deviceId,
    );
    _tasks.insert(0, t);
    _recomputeParents(goalId);
    _logOp('tasks', t.id, 'upsert', t.version);
    await _persist();
  }

  /// Exports only Goals Module data as portable JSON.
  String exportGoalsJson() => const JsonEncoder.withIndent('  ').convert({
        'schemaVersion': 2,
        'module': 'do7a_hub_goals',
        'exportedAt': _now(),
        'lifeAreas': lifeAreas.map((e) => e.toJson()).toList(),
        'goals': _goals.map((e) => e.toJson()).toList(),
        'projects': _projects.map((e) => e.toJson()).toList(),
        'progressLogs': progressLogs.map((e) => e.toJson()).toList(),
        'goalRelations': goalRelations.map((e) => e.toJson()).toList(),
        'reviews': reviews.map((e) => e.toJson()).toList(),
        'journalEntries': _journalEntries.map((e) => e.toJson()).toList(),
        'goalTemplates': goalTemplates.map((e) => e.toJson()).toList(),
        'visionItems': visionItems.map((e) => e.toJson()).toList(),
        'goalHistory': goalHistory.map((e) => e.toJson()).toList(),
      });

  /// Imports Goals Module JSON exported via exportGoalsJson() (merges safely by ID).
  Future<bool> importGoalsJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic> || decoded['module'] != 'do7a_hub_goals') {
        return false;
      }
      List<T> parseList<T>(String key, T Function(Map<String, dynamic>) fn) =>
          (decoded[key] as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(fn)
              .toList();

      void mergeById<T>(List<T> target, List<T> incoming, String Function(T) idOf) {
        final existingIds = target.map(idOf).toSet();
        for (final item in incoming) {
          if (existingIds.add(idOf(item))) {
            target.add(item);
          }
        }
      }

      mergeById(lifeAreas, parseList('lifeAreas', LifeAreaRecord.fromJson), (e) => e.id);
      mergeById(_goals, parseList('goals', GoalRecord.fromJson), (e) => e.id);
      mergeById(_projects, parseList('projects', ProjectRecord.fromJson), (e) => e.id);
      mergeById(progressLogs, parseList('progressLogs', ProgressLogRecord.fromJson), (e) => e.id);
      mergeById(goalRelations, parseList('goalRelations', GoalRelationRecord.fromJson), (e) => e.id);
      mergeById(reviews, parseList('reviews', ReviewRecord.fromJson), (e) => e.id);
      mergeById(_journalEntries, parseList('journalEntries', JournalEntryRecord.fromJson), (e) => e.id);
      mergeById(goalTemplates, parseList('goalTemplates', GoalTemplateRecord.fromJson), (e) => e.id);
      mergeById(visionItems, parseList('visionItems', VisionBoardItem.fromJson), (e) => e.id);
      mergeById(goalHistory, parseList('goalHistory', GoalHistoryEvent.fromJson), (e) => e.id);
      _ensureGoalsDefaults();
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Automatically updates progress of active goals linked to sibling apps.
  Future<int> autoSyncLinkedGoals() async {
    var changed = 0;
    for (var i = 0; i < _goals.length; i++) {
      final g = _goals[i];
      if (g.deletedAt != null || g.status != GoalStatus.active || g.linkedModule == null) continue;

      double? nextValue;
      int? nextPct;
      switch (g.linkedModule) {
        case 'finance':
          final fin = myFinanceSummary;
          if (fin != null) {
            if (g.type == GoalType.numeric) {
              nextValue = (fin.netBalanceMinor / 100.0).clamp(0, double.infinity);
            } else {
              nextPct = fin.savingsRatePct.clamp(0, 100);
            }
          }
        case 'habits':
          final hab = habits360Summary;
          if (hab != null) {
            if (g.type == GoalType.numeric || g.type == GoalType.frequency) {
              nextValue = hab.doneToday.toDouble();
            } else {
              nextPct = hab.completionPct.clamp(0, 100);
            }
          }
        case 'cardmemo':
          final cm = cardMemoSummary;
          if (cm != null) {
            if (g.type == GoalType.duration) {
              nextValue = cm.reviewMinutesToday.toDouble();
            } else if (g.type == GoalType.numeric) {
              nextValue = cm.weeklyTotalItems.toDouble();
            }
          }
        case 'knowledge':
          final kn = do7aKnowledgeSummary;
          if (kn != null) {
            if (g.type == GoalType.numeric) {
              nextValue = kn.totalNotes.toDouble();
            } else if (g.type == GoalType.duration) {
              nextValue = kn.studyMinutesToday.toDouble();
            }
          }
      }

      if (nextValue != null && nextValue != g.metric.currentValue) {
        await updateGoalAdvanced(id: g.id, metric: g.metric.copyWith(currentValue: nextValue));
        changed++;
      } else if (nextPct != null && nextPct != g.progress) {
        await updateGoalAdvanced(id: g.id, manualProgress: nextPct);
        changed++;
      }
    }
    return changed;
  }

  /// Writes a full JSON backup directly into the linked Do7aHubSync folder via SAF.
  Future<bool> backupToSafFolder() async {
    if (!safFolderLinked) return false;
    final jsonStr = await exportBackupString();
    final today = DateUtil.todayISO();
    final ok = await SafSyncService.writeBackup('do7a_hub_backup_$today.json', jsonStr);
    if (ok) {
      lastBackupAt = _now();
      await _persist();
    }
    return ok;
  }
}



