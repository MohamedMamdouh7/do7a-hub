// Domain models for Do7a Hub (local-first, sync-ready with tombstones & versions).

import 'goals_models.dart';

class SubtaskItem {
  SubtaskItem({required this.id, required this.title, this.done = false});
  final String id;
  final String title;
  final bool done;

  SubtaskItem copyWith({String? title, bool? done}) =>
      SubtaskItem(id: id, title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};
  factory SubtaskItem.fromJson(Map<String, dynamic> j) => SubtaskItem(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        done: j['done'] as bool? ?? false,
      );
}

class MilestoneItem {
  MilestoneItem({required this.id, required this.title, this.done = false, this.targetDate = ''});
  final String id;
  final String title;
  final bool done;
  final String targetDate;

  MilestoneItem copyWith({String? title, bool? done, String? targetDate}) => MilestoneItem(
        id: id,
        title: title ?? this.title,
        done: done ?? this.done,
        targetDate: targetDate ?? this.targetDate,
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done, 'targetDate': targetDate};
  factory MilestoneItem.fromJson(Map<String, dynamic> j) => MilestoneItem(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        done: j['done'] as bool? ?? false,
        targetDate: j['targetDate'] as String? ?? '',
      );
}

class TaskRecord {
  TaskRecord({
    required this.id,
    required this.title,
    this.notes = '',
    this.priority = 'medium',
    this.dueDate = '',
    this.category = 'Personal',
    this.recurrence = 'none',
    this.completed = false,
    this.completedAt,
    this.subtasks = const [],
    this.goalId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String notes;
  final String priority; // low | medium | high | urgent
  final String dueDate;
  final String category;
  final String recurrence; // none | daily | weekly | monthly
  final bool completed;
  final String? completedAt;
  final List<SubtaskItem> subtasks;
  final String? goalId;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  TaskRecord copyWith({
    String? title,
    String? notes,
    String? priority,
    String? dueDate,
    String? category,
    String? recurrence,
    bool? completed,
    String? completedAt,
    bool clearCompletedAt = false,
    List<SubtaskItem>? subtasks,
    String? goalId,
    String? updatedAt,
    String? deletedAt,
    int? version,
  }) =>
      TaskRecord(
        id: id,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        priority: priority ?? this.priority,
        dueDate: dueDate ?? this.dueDate,
        category: category ?? this.category,
        recurrence: recurrence ?? this.recurrence,
        completed: completed ?? this.completed,
        completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
        subtasks: subtasks ?? this.subtasks,
        goalId: goalId ?? this.goalId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'priority': priority,
        'dueDate': dueDate,
        'category': category,
        'recurrence': recurrence,
        'completed': completed,
        'completedAt': completedAt,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'goalId': goalId,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory TaskRecord.fromJson(Map<String, dynamic> j) => TaskRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        priority: j['priority'] as String? ?? 'medium',
        dueDate: j['dueDate'] as String? ?? '',
        category: j['category'] as String? ?? 'Personal',
        recurrence: j['recurrence'] as String? ?? 'none',
        completed: j['completed'] as bool? ?? false,
        completedAt: j['completedAt'] as String?,
        subtasks: (j['subtasks'] as List<dynamic>? ?? [])
            .map((e) => SubtaskItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        goalId: j['goalId'] as String?,
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class GoalRecord {
  GoalRecord({
    required this.id,
    required this.title,
    this.description = '',
    this.category = 'Career',
    this.lifeAreaId = '',
    this.parentGoalId,
    this.level = GoalHierarchyLevel.goal,
    this.type = GoalType.percentage,
    this.status = GoalStatus.active,
    this.priority = 'medium',
    this.startDate = '',
    this.targetDate = '',
    this.progress = 0,
    this.weight = 1,
    this.notes = '',
    this.tags = const [],
    this.metric = const GoalMetricConfig(),
    this.milestones = const [],
    this.weightedMilestones = const [],
    this.linkedModule,
    this.postponeHistory = const [],
    this.completedAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String lifeAreaId;
  final String? parentGoalId;
  final GoalHierarchyLevel level;
  final GoalType type;
  final GoalStatus status;
  final String priority;
  final String startDate;
  final String targetDate;
  final int progress;
  final double weight;
  final String notes;
  final List<String> tags;
  final GoalMetricConfig metric;
  final List<MilestoneItem> milestones;
  final List<WeightedMilestone> weightedMilestones;
  final String? linkedModule; // 'finance' | 'habits' | 'cardmemo' | 'knowledge'
  final List<String> postponeHistory;
  final String? completedAt;
  final String? archivedAt;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  GoalRecord copyWith({
    String? title,
    String? description,
    String? category,
    String? lifeAreaId,
    String? parentGoalId,
    bool clearParentGoalId = false,
    GoalHierarchyLevel? level,
    GoalType? type,
    GoalStatus? status,
    String? priority,
    String? startDate,
    String? targetDate,
    int? progress,
    double? weight,
    String? notes,
    List<String>? tags,
    GoalMetricConfig? metric,
    List<MilestoneItem>? milestones,
    List<WeightedMilestone>? weightedMilestones,
    String? linkedModule,
    bool clearLinkedModule = false,
    List<String>? postponeHistory,
    String? completedAt,
    bool clearCompletedAt = false,
    String? archivedAt,
    bool clearArchivedAt = false,
    String? updatedAt,
    String? deletedAt,
    int? version,
  }) =>
      GoalRecord(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        lifeAreaId: lifeAreaId ?? this.lifeAreaId,
        parentGoalId: clearParentGoalId ? null : (parentGoalId ?? this.parentGoalId),
        level: level ?? this.level,
        type: type ?? this.type,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        startDate: startDate ?? this.startDate,
        targetDate: targetDate ?? this.targetDate,
        progress: progress ?? this.progress,
        weight: weight ?? this.weight,
        notes: notes ?? this.notes,
        tags: tags ?? this.tags,
        metric: metric ?? this.metric,
        milestones: milestones ?? this.milestones,
        weightedMilestones: weightedMilestones ?? this.weightedMilestones,
        linkedModule: clearLinkedModule ? null : (linkedModule ?? this.linkedModule),
        postponeHistory: postponeHistory ?? this.postponeHistory,
        completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
        archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  static String inferAreaId(String category) => switch (category.toLowerCase()) {
        'religion' || 'spirituality' => 'area_religion',
        'career' || 'work' || 'business' => 'area_career',
        'learning' || 'education' || 'skills' => 'area_learning',
        'health' || 'fitness' => 'area_health',
        'finance' || 'money' || 'wealth' => 'area_finance',
        'family' || 'relationships' => 'area_family',
        'lifestyle' || 'home' || 'household' => 'area_lifestyle',
        _ => 'area_personal',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'lifeAreaId': lifeAreaId.isEmpty ? inferAreaId(category) : lifeAreaId,
        'parentGoalId': parentGoalId,
        'level': level.name,
        'type': type.name,
        'status': status.name,
        'priority': priority,
        'startDate': startDate,
        'targetDate': targetDate,
        'progress': progress,
        'weight': weight,
        'notes': notes,
        'tags': tags,
        'metric': metric.toJson(),
        'milestones': milestones.map((m) => m.toJson()).toList(),
        'weightedMilestones': weightedMilestones.map((m) => m.toJson()).toList(),
        'linkedModule': linkedModule,
        'postponeHistory': postponeHistory,
        'completedAt': completedAt,
        'archivedAt': archivedAt,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory GoalRecord.fromJson(Map<String, dynamic> j) {
    final category = j['category'] as String? ?? 'Career';
    final rawProgress = j['progress'] as int? ?? 0;
    final rawStatus = j['status'] as String?;
    final legacyMilestones = (j['milestones'] as List<dynamic>? ?? [])
        .map((e) => MilestoneItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final weighted = (j['weightedMilestones'] as List<dynamic>? ?? [])
        .map((e) => WeightedMilestone.fromJson(e as Map<String, dynamic>))
        .toList();
    return GoalRecord(
      id: j['id'] as String,
      title: j['title'] as String? ?? '',
      description: j['description'] as String? ?? '',
      category: category,
      lifeAreaId: (j['lifeAreaId'] as String?)?.isNotEmpty == true
          ? j['lifeAreaId'] as String
          : inferAreaId(category),
      parentGoalId: j['parentGoalId'] as String?,
      level: GoalHierarchyLevel.fromName(j['level'] as String?),
      type: j['type'] != null
          ? GoalType.fromName(j['type'] as String?)
          : (weighted.isNotEmpty || legacyMilestones.isNotEmpty ? GoalType.milestone : GoalType.percentage),
      status: rawStatus != null
          ? GoalStatus.fromName(rawStatus)
          : (rawProgress >= 100 ? GoalStatus.completed : GoalStatus.active),
      priority: j['priority'] as String? ?? 'medium',
      startDate: j['startDate'] as String? ?? '',
      targetDate: j['targetDate'] as String? ?? '',
      progress: rawProgress,
      weight: (j['weight'] as num?)?.toDouble() ?? 1,
      notes: j['notes'] as String? ?? '',
      tags: (j['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      metric: j['metric'] is Map<String, dynamic>
          ? GoalMetricConfig.fromJson(j['metric'] as Map<String, dynamic>)
          : GoalMetricConfig(currentValue: rawProgress.toDouble(), targetValue: 100, unit: '%'),
      milestones: legacyMilestones,
      weightedMilestones: weighted,
      linkedModule: j['linkedModule'] as String?,
      postponeHistory: (j['postponeHistory'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      completedAt: j['completedAt'] as String?,
      archivedAt: j['archivedAt'] as String?,
      createdAt: j['createdAt'] as String? ?? '',
      updatedAt: j['updatedAt'] as String? ?? '',
      deletedAt: j['deletedAt'] as String?,
      version: j['version'] as int? ?? 1,
      deviceId: j['deviceId'] as String? ?? 'local',
    );
  }
}

class HabitRecord {
  HabitRecord({
    required this.id,
    required this.title,
    this.category = 'Health',
    this.targetPerWeek = 7,
    this.reminderTime = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String category;
  final int targetPerWeek;
  final String reminderTime;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  HabitRecord copyWith({
    String? title,
    String? category,
    int? targetPerWeek,
    String? reminderTime,
    String? notes,
    String? updatedAt,
    String? deletedAt,
    int? version,
  }) =>
      HabitRecord(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        targetPerWeek: targetPerWeek ?? this.targetPerWeek,
        reminderTime: reminderTime ?? this.reminderTime,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'targetPerWeek': targetPerWeek,
        'reminderTime': reminderTime,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory HabitRecord.fromJson(Map<String, dynamic> j) => HabitRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        category: j['category'] as String? ?? 'Health',
        targetPerWeek: j['targetPerWeek'] as int? ?? 7,
        reminderTime: j['reminderTime'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class HabitLogRecord {
  HabitLogRecord({
    required this.id,
    required this.habitId,
    required this.date,
    this.status = 'done', // done | skip
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String habitId;
  final String date;
  final String status; // done | skip (Habit360 freeze support)
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  bool get completed => status == 'done';

  Map<String, dynamic> toJson() => {
        'id': id,
        'habitId': habitId,
        'date': date,
        'status': status,
        'completed': completed,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory HabitLogRecord.fromJson(Map<String, dynamic> j) => HabitLogRecord(
        id: j['id'] as String,
        habitId: j['habitId'] as String? ?? '',
        date: j['date'] as String? ?? '',
        status: j['status'] as String? ?? ((j['completed'] as bool? ?? true) ? 'done' : 'skip'),
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class WorkoutRecord {
  WorkoutRecord({
    required this.id,
    required this.title,
    required this.date,
    this.durationMinutes = 30,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String date;
  final int durationMinutes;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'durationMinutes': durationMinutes,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory WorkoutRecord.fromJson(Map<String, dynamic> j) => WorkoutRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        date: j['date'] as String? ?? '',
        durationMinutes: j['durationMinutes'] as int? ?? 30,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class SubjectRecord {
  SubjectRecord({
    required this.id,
    required this.name,
    required this.nameAr,
    this.category = 'custom',
    this.courseName = '',
    this.targetHours = 20,
    this.completedHours = 0,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String name;
  final String nameAr;
  final String category;
  final String courseName;
  final double targetHours;
  final double completedHours;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  SubjectRecord copyWith({
    String? name,
    String? nameAr,
    String? courseName,
    double? targetHours,
    double? completedHours,
    String? notes,
    String? deletedAt,
    String? updatedAt,
    int? version,
  }) =>
      SubjectRecord(
        id: id,
        name: name ?? this.name,
        nameAr: nameAr ?? this.nameAr,
        category: category,
        courseName: courseName ?? this.courseName,
        targetHours: targetHours ?? this.targetHours,
        completedHours: completedHours ?? this.completedHours,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'nameAr': nameAr,
        'category': category,
        'courseName': courseName,
        'targetHours': targetHours,
        'completedHours': completedHours,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory SubjectRecord.fromJson(Map<String, dynamic> j) => SubjectRecord(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        nameAr: j['nameAr'] as String? ?? (j['name'] as String? ?? ''),
        category: j['category'] as String? ?? 'custom',
        courseName: j['courseName'] as String? ?? '',
        targetHours: (j['targetHours'] as num?)?.toDouble() ?? 20,
        completedHours: (j['completedHours'] as num?)?.toDouble() ?? 0,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class StudySessionRecord {
  StudySessionRecord({
    required this.id,
    required this.subjectId,
    required this.topic,
    required this.date,
    required this.durationMinutes,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String subjectId;
  final String topic;
  final String date;
  final int durationMinutes;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'topic': topic,
        'date': date,
        'durationMinutes': durationMinutes,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory StudySessionRecord.fromJson(Map<String, dynamic> j) => StudySessionRecord(
        id: j['id'] as String,
        subjectId: j['subjectId'] as String? ?? '',
        topic: j['topic'] as String? ?? '',
        date: j['date'] as String? ?? '',
        durationMinutes: j['durationMinutes'] as int? ?? 30,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class FlashcardRecord {
  FlashcardRecord({
    required this.id,
    required this.subjectId,
    required this.front,
    required this.back,
    this.easeFactor = 2.5,
    this.intervalDays = 1,
    this.repetitions = 0,
    required this.nextReviewDate,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String subjectId;
  final String front;
  final String back;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final String nextReviewDate;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  FlashcardRecord copyWith({
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    String? nextReviewDate,
    String? updatedAt,
    int? version,
  }) =>
      FlashcardRecord(
        id: id,
        subjectId: subjectId,
        front: front,
        back: back,
        easeFactor: easeFactor ?? this.easeFactor,
        intervalDays: intervalDays ?? this.intervalDays,
        repetitions: repetitions ?? this.repetitions,
        nextReviewDate: nextReviewDate ?? this.nextReviewDate,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'front': front,
        'back': back,
        'easeFactor': easeFactor,
        'intervalDays': intervalDays,
        'repetitions': repetitions,
        'nextReviewDate': nextReviewDate,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory FlashcardRecord.fromJson(Map<String, dynamic> j) => FlashcardRecord(
        id: j['id'] as String,
        subjectId: j['subjectId'] as String? ?? '',
        front: j['front'] as String? ?? '',
        back: j['back'] as String? ?? '',
        easeFactor: (j['easeFactor'] as num?)?.toDouble() ?? 2.5,
        intervalDays: j['intervalDays'] as int? ?? 1,
        repetitions: j['repetitions'] as int? ?? 0,
        nextReviewDate: j['nextReviewDate'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class TransactionRecord {
  TransactionRecord({
    required this.id,
    required this.type, // income | expense
    required this.amountMinor,
    this.currency = 'EGP',
    required this.category,
    required this.title,
    required this.date,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String type;
  final int amountMinor;
  final String currency;
  final String category;
  final String title;
  final String date;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'amountMinor': amountMinor,
        'currency': currency,
        'category': category,
        'title': title,
        'date': date,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory TransactionRecord.fromJson(Map<String, dynamic> j) => TransactionRecord(
        id: j['id'] as String,
        type: j['type'] as String? ?? 'expense',
        amountMinor: j['amountMinor'] as int? ?? 0,
        currency: j['currency'] as String? ?? 'EGP',
        category: j['category'] as String? ?? 'General',
        title: j['title'] as String? ?? '',
        date: j['date'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class RecurringFinanceRuleRecord {
  RecurringFinanceRuleRecord({
    required this.id,
    required this.seriesId,
    required this.title,
    required this.type,
    required this.amountMinor,
    this.currency = 'EGP',
    required this.category,
    this.dayOfMonth = 1,
    required this.effectiveFromMonth,
    this.endMonth,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String seriesId;
  final String title;
  final String type;
  final int amountMinor;
  final String currency;
  final String category;
  final int dayOfMonth;
  final String effectiveFromMonth;
  final String? endMonth;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  RecurringFinanceRuleRecord copyWith({String? endMonth, String? updatedAt, String? deletedAt, int? version}) =>
      RecurringFinanceRuleRecord(
        id: id,
        seriesId: seriesId,
        title: title,
        type: type,
        amountMinor: amountMinor,
        currency: currency,
        category: category,
        dayOfMonth: dayOfMonth,
        effectiveFromMonth: effectiveFromMonth,
        endMonth: endMonth ?? this.endMonth,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'seriesId': seriesId,
        'title': title,
        'type': type,
        'amountMinor': amountMinor,
        'currency': currency,
        'category': category,
        'dayOfMonth': dayOfMonth,
        'effectiveFromMonth': effectiveFromMonth,
        'endMonth': endMonth,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory RecurringFinanceRuleRecord.fromJson(Map<String, dynamic> j) => RecurringFinanceRuleRecord(
        id: j['id'] as String,
        seriesId: j['seriesId'] as String? ?? (j['id'] as String),
        title: j['title'] as String? ?? '',
        type: j['type'] as String? ?? 'expense',
        amountMinor: j['amountMinor'] as int? ?? 0,
        currency: j['currency'] as String? ?? 'EGP',
        category: j['category'] as String? ?? 'Bills',
        dayOfMonth: j['dayOfMonth'] as int? ?? 1,
        effectiveFromMonth: j['effectiveFromMonth'] as String? ?? '',
        endMonth: j['endMonth'] as String?,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class RecurringOverrideRecord {
  RecurringOverrideRecord({
    required this.id,
    required this.seriesId,
    required this.month,
    this.amountMinor,
    this.title,
    this.skipped = false,
    this.paid = false,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String seriesId;
  final String month;
  final int? amountMinor;
  final String? title;
  final bool skipped;
  final bool paid;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'seriesId': seriesId,
        'month': month,
        'amountMinor': amountMinor,
        'title': title,
        'skipped': skipped,
        'paid': paid,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory RecurringOverrideRecord.fromJson(Map<String, dynamic> j) => RecurringOverrideRecord(
        id: j['id'] as String,
        seriesId: j['seriesId'] as String? ?? '',
        month: j['month'] as String? ?? '',
        amountMinor: j['amountMinor'] as int?,
        title: j['title'] as String?,
        skipped: j['skipped'] as bool? ?? false,
        paid: j['paid'] as bool? ?? false,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class BillRecord {
  BillRecord({
    required this.id,
    required this.title,
    this.kind = 'bill', // bill | installment | subscription
    required this.amountMinor,
    this.currency = 'EGP',
    required this.dueDate,
    this.paid = false,
    this.installmentsTotal = 0,
    this.installmentsPaid = 0,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String kind;
  final int amountMinor;
  final String currency;
  final String dueDate;
  final bool paid;
  final int installmentsTotal;
  final int installmentsPaid;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  BillRecord copyWith({bool? paid, int? installmentsPaid, String? updatedAt, int? version}) => BillRecord(
        id: id,
        title: title,
        kind: kind,
        amountMinor: amountMinor,
        currency: currency,
        dueDate: dueDate,
        paid: paid ?? this.paid,
        installmentsTotal: installmentsTotal,
        installmentsPaid: installmentsPaid ?? this.installmentsPaid,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'kind': kind,
        'amountMinor': amountMinor,
        'currency': currency,
        'dueDate': dueDate,
        'paid': paid,
        'installmentsTotal': installmentsTotal,
        'installmentsPaid': installmentsPaid,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory BillRecord.fromJson(Map<String, dynamic> j) => BillRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        kind: j['kind'] as String? ?? 'bill',
        amountMinor: j['amountMinor'] as int? ?? 0,
        currency: j['currency'] as String? ?? 'EGP',
        dueDate: j['dueDate'] as String? ?? '',
        paid: j['paid'] as bool? ?? false,
        installmentsTotal: j['installmentsTotal'] as int? ?? 0,
        installmentsPaid: j['installmentsPaid'] as int? ?? 0,
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class SavingsGoalRecord {
  SavingsGoalRecord({
    required this.id,
    required this.title,
    required this.targetMinor,
    required this.savedMinor,
    this.currency = 'EGP',
    this.targetDate = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final int targetMinor;
  final int savedMinor;
  final String currency;
  final String targetDate;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  SavingsGoalRecord copyWith({int? savedMinor, String? updatedAt, int? version}) => SavingsGoalRecord(
        id: id,
        title: title,
        targetMinor: targetMinor,
        savedMinor: savedMinor ?? this.savedMinor,
        currency: currency,
        targetDate: targetDate,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetMinor': targetMinor,
        'savedMinor': savedMinor,
        'currency': currency,
        'targetDate': targetDate,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory SavingsGoalRecord.fromJson(Map<String, dynamic> j) => SavingsGoalRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        targetMinor: j['targetMinor'] as int? ?? 0,
        savedMinor: j['savedMinor'] as int? ?? 0,
        currency: j['currency'] as String? ?? 'EGP',
        targetDate: j['targetDate'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class NoteRecord {
  NoteRecord({
    required this.id,
    required this.title,
    this.content = '',
    this.folder = 'General',
    this.tags = const [],
    this.favorite = false,
    this.pinnedToDashboard = false,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String content;
  final String folder;
  final List<String> tags;
  final bool favorite;
  final bool pinnedToDashboard;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  NoteRecord copyWith({
    String? title,
    String? content,
    String? folder,
    bool? favorite,
    bool? pinnedToDashboard,
    String? updatedAt,
    String? deletedAt,
    int? version,
  }) =>
      NoteRecord(
        id: id,
        title: title ?? this.title,
        content: content ?? this.content,
        folder: folder ?? this.folder,
        tags: tags,
        favorite: favorite ?? this.favorite,
        pinnedToDashboard: pinnedToDashboard ?? this.pinnedToDashboard,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'folder': folder,
        'tags': tags,
        'favorite': favorite,
        'pinnedToDashboard': pinnedToDashboard,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory NoteRecord.fromJson(Map<String, dynamic> j) => NoteRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        content: j['content'] as String? ?? '',
        folder: j['folder'] as String? ?? 'General',
        tags: (j['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        favorite: j['favorite'] as bool? ?? false,
        pinnedToDashboard: j['pinnedToDashboard'] as bool? ?? false,
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class PlantRecord {
  PlantRecord({
    required this.id,
    required this.name,
    this.species = '',
    this.location = 'Balcony',
    this.wateringIntervalDays = 3,
    required this.lastWateredDate,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String name;
  final String species;
  final String location;
  final int wateringIntervalDays;
  final String lastWateredDate;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  PlantRecord copyWith({String? lastWateredDate, String? updatedAt, int? version}) => PlantRecord(
        id: id,
        name: name,
        species: species,
        location: location,
        wateringIntervalDays: wateringIntervalDays,
        lastWateredDate: lastWateredDate ?? this.lastWateredDate,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'species': species,
        'location': location,
        'wateringIntervalDays': wateringIntervalDays,
        'lastWateredDate': lastWateredDate,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory PlantRecord.fromJson(Map<String, dynamic> j) => PlantRecord(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        species: j['species'] as String? ?? '',
        location: j['location'] as String? ?? 'Balcony',
        wateringIntervalDays: j['wateringIntervalDays'] as int? ?? 3,
        lastWateredDate: j['lastWateredDate'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class MaintenanceRecord {
  MaintenanceRecord({
    required this.id,
    required this.title,
    this.appliance = '',
    this.dueDate = '',
    this.status = 'scheduled',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String appliance;
  final String dueDate;
  final String status; // scheduled | done | overdue
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  MaintenanceRecord copyWith({String? status, String? updatedAt, int? version}) => MaintenanceRecord(
        id: id,
        title: title,
        appliance: appliance,
        dueDate: dueDate,
        status: status ?? this.status,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'appliance': appliance,
        'dueDate': dueDate,
        'status': status,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory MaintenanceRecord.fromJson(Map<String, dynamic> j) => MaintenanceRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        appliance: j['appliance'] as String? ?? '',
        dueDate: j['dueDate'] as String? ?? '',
        status: j['status'] as String? ?? 'scheduled',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class ShoppingItemRecord {
  ShoppingItemRecord({
    required this.id,
    required this.name,
    this.quantity = '1',
    this.category = 'Groceries',
    this.checked = false,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String name;
  final String quantity;
  final String category;
  final bool checked;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  ShoppingItemRecord copyWith({bool? checked, String? updatedAt, int? version}) => ShoppingItemRecord(
        id: id,
        name: name,
        quantity: quantity,
        category: category,
        checked: checked ?? this.checked,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt,
        version: version ?? this.version,
        deviceId: deviceId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'category': category,
        'checked': checked,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory ShoppingItemRecord.fromJson(Map<String, dynamic> j) => ShoppingItemRecord(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        quantity: j['quantity'] as String? ?? '1',
        category: j['category'] as String? ?? 'Groceries',
        checked: j['checked'] as bool? ?? false,
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class CalendarEventRecord {
  CalendarEventRecord({
    required this.id,
    required this.title,
    required this.date,
    this.time = '',
    this.category = 'Personal',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
    required this.deviceId,
  });

  final String id;
  final String title;
  final String date;
  final String time;
  final String category;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int version;
  final String deviceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'time': time,
        'category': category,
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
        'version': version,
        'deviceId': deviceId,
      };

  factory CalendarEventRecord.fromJson(Map<String, dynamic> j) => CalendarEventRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        date: j['date'] as String? ?? '',
        time: j['time'] as String? ?? '',
        category: j['category'] as String? ?? 'Personal',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
      );
}

class SyncOperation {
  SyncOperation({
    required this.opId,
    required this.table,
    required this.recordId,
    required this.action,
    required this.version,
    required this.deviceId,
    required this.timestamp,
  });

  final String opId;
  final String table;
  final String recordId;
  final String action; // upsert | delete
  final int version;
  final String deviceId;
  final String timestamp;

  Map<String, dynamic> toJson() => {
        'opId': opId,
        'table': table,
        'recordId': recordId,
        'action': action,
        'version': version,
        'deviceId': deviceId,
        'timestamp': timestamp,
      };

  factory SyncOperation.fromJson(Map<String, dynamic> j) => SyncOperation(
        opId: j['opId'] as String? ?? '',
        table: j['table'] as String? ?? '',
        recordId: j['recordId'] as String? ?? '',
        action: j['action'] as String? ?? 'upsert',
        version: j['version'] as int? ?? 1,
        deviceId: j['deviceId'] as String? ?? 'local',
        timestamp: j['timestamp'] as String? ?? '',
      );
}
