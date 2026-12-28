import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// Enums & Helpers
// ---------------------------------------------------------------------------

enum GoalType {
  checklist,
  numeric,
  percentage,
  milestone,
  boolean,
  duration,
  frequency;

  String label(bool isAr) => switch (this) {
        GoalType.checklist => isAr ? 'قائمة مهام' : 'Checklist',
        GoalType.numeric => isAr ? 'رقمي' : 'Numeric',
        GoalType.percentage => isAr ? 'نسبة مئوية' : 'Percentage',
        GoalType.milestone => isAr ? 'معالم موزونة' : 'Milestones',
        GoalType.boolean => isAr ? 'منجز / لا' : 'Done / Not Done',
        GoalType.duration => isAr ? 'مدة زمنية' : 'Duration',
        GoalType.frequency => isAr ? 'تكرار' : 'Frequency',
      };

  static GoalType fromName(String? name) => GoalType.values.firstWhere(
        (e) => e.name == name,
        orElse: () => GoalType.percentage,
      );
}

enum GoalStatus {
  planned,
  active,
  onHold,
  completed,
  cancelled,
  archived;

  String label(bool isAr) => switch (this) {
        GoalStatus.planned => isAr ? 'مخطط' : 'Planned',
        GoalStatus.active => isAr ? 'نشط' : 'Active',
        GoalStatus.onHold => isAr ? 'متوقف مؤقتاً' : 'On Hold',
        GoalStatus.completed => isAr ? 'مكتمل' : 'Completed',
        GoalStatus.cancelled => isAr ? 'ملغي' : 'Cancelled',
        GoalStatus.archived => isAr ? 'مؤرشف' : 'Archived',
      };

  static GoalStatus fromName(String? name) => GoalStatus.values.firstWhere(
        (e) => e.name == name,
        orElse: () => GoalStatus.active,
      );
}

enum GoalHierarchyLevel {
  vision,
  longTerm,
  annual,
  goal;

  String label(bool isAr) => switch (this) {
        GoalHierarchyLevel.vision => isAr ? 'رؤية حياة' : 'Life Vision',
        GoalHierarchyLevel.longTerm => isAr ? 'طويل المدى' : 'Long-Term',
        GoalHierarchyLevel.annual => isAr ? 'سنوي' : 'Annual',
        GoalHierarchyLevel.goal => isAr ? 'هدف' : 'Goal',
      };

  static GoalHierarchyLevel fromName(String? name) => GoalHierarchyLevel.values.firstWhere(
        (e) => e.name == name,
        orElse: () => GoalHierarchyLevel.goal,
      );
}

// ---------------------------------------------------------------------------
// 1. Life Areas (fully customizable, 8 defaults seeded on init)
// ---------------------------------------------------------------------------

class LifeAreaRecord {
  const LifeAreaRecord({
    required this.id,
    required this.name,
    required this.nameAr,
    this.description = '',
    this.colorHex = '#2DD4BF',
    this.iconKey = 'star',
    this.sortOrder = 0,
    this.archived = false,
  });

  final String id;
  final String name;
  final String nameAr;
  final String description;
  final String colorHex;
  final String iconKey;
  final int sortOrder;
  final bool archived;

  String displayName(bool isAr) => isAr ? (nameAr.isNotEmpty ? nameAr : name) : (name.isNotEmpty ? name : nameAr);

  Color get color {
    final cleaned = colorHex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final v = int.tryParse('FF$cleaned', radix: 16);
      if (v != null) return Color(v);
    }
    return const Color(0xFF2DD4BF);
  }

  IconData get icon => iconForKey(iconKey);

  static IconData iconForKey(String key) => switch (key) {
        'mosque' || 'spirituality' => Icons.self_improvement_rounded,
        'work' || 'career' => Icons.work_outline_rounded,
        'school' || 'learning' => Icons.school_outlined,
        'fitness' || 'health' => Icons.favorite_outline_rounded,
        'money' || 'finance' => Icons.account_balance_wallet_outlined,
        'family' => Icons.groups_outlined,
        'lifestyle' => Icons.explore_outlined,
        'growth' => Icons.psychology_outlined,
        'home' => Icons.home_outlined,
        'flag' => Icons.flag_outlined,
        _ => Icons.star_outline_rounded,
      };

  static List<LifeAreaRecord> defaults() => [
        const LifeAreaRecord(id: 'area_religion', name: 'Religion & Spirituality', nameAr: 'الدين والروحانيات', colorHex: '#10B981', iconKey: 'spirituality', sortOrder: 0),
        const LifeAreaRecord(id: 'area_career', name: 'Career & Business', nameAr: 'المهنة والعمل', colorHex: '#3B82F6', iconKey: 'career', sortOrder: 1),
        const LifeAreaRecord(id: 'area_learning', name: 'Learning & Skills', nameAr: 'التعلم والمهارات', colorHex: '#F59E0B', iconKey: 'learning', sortOrder: 2),
        const LifeAreaRecord(id: 'area_health', name: 'Health & Fitness', nameAr: 'الصحة واللياقة', colorHex: '#EF4444', iconKey: 'health', sortOrder: 3),
        const LifeAreaRecord(id: 'area_finance', name: 'Finance & Wealth', nameAr: 'المال والثروة', colorHex: '#14B8A6', iconKey: 'finance', sortOrder: 4),
        const LifeAreaRecord(id: 'area_family', name: 'Family & Relationships', nameAr: 'الأسرة والعلاقات', colorHex: '#EC4899', iconKey: 'family', sortOrder: 5),
        const LifeAreaRecord(id: 'area_lifestyle', name: 'Lifestyle & Experiences', nameAr: 'أسلوب الحياة والتجارب', colorHex: '#8B5CF6', iconKey: 'lifestyle', sortOrder: 6),
        const LifeAreaRecord(id: 'area_personal', name: 'Personal Development', nameAr: 'التطوير الشخصي', colorHex: '#06B6D4', iconKey: 'growth', sortOrder: 7),
      ];

  LifeAreaRecord copyWith({
    String? name,
    String? nameAr,
    String? description,
    String? colorHex,
    String? iconKey,
    int? sortOrder,
    bool? archived,
  }) =>
      LifeAreaRecord(
        id: id,
        name: name ?? this.name,
        nameAr: nameAr ?? this.nameAr,
        description: description ?? this.description,
        colorHex: colorHex ?? this.colorHex,
        iconKey: iconKey ?? this.iconKey,
        sortOrder: sortOrder ?? this.sortOrder,
        archived: archived ?? this.archived,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'nameAr': nameAr,
        'description': description,
        'colorHex': colorHex,
        'iconKey': iconKey,
        'sortOrder': sortOrder,
        'archived': archived,
      };

  factory LifeAreaRecord.fromJson(Map<String, dynamic> j) => LifeAreaRecord(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        nameAr: j['nameAr'] as String? ?? (j['name'] as String? ?? ''),
        description: j['description'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#2DD4BF',
        iconKey: j['iconKey'] as String? ?? 'star',
        sortOrder: j['sortOrder'] as int? ?? 0,
        archived: j['archived'] as bool? ?? false,
      );
}

// ---------------------------------------------------------------------------
// 2. Metrics & Postponement History
// ---------------------------------------------------------------------------

class GoalMetricConfig {
  const GoalMetricConfig({
    this.currentValue = 0,
    this.targetValue = 100,
    this.unit = '%',
    this.allowOverflow = false,
    this.periodDays = 7,
  });

  final double currentValue;
  final double targetValue;
  final String unit;
  final bool allowOverflow;
  final int periodDays;

  GoalMetricConfig copyWith({
    double? currentValue,
    double? targetValue,
    String? unit,
    bool? allowOverflow,
    int? periodDays,
  }) =>
      GoalMetricConfig(
        currentValue: currentValue ?? this.currentValue,
        targetValue: targetValue ?? this.targetValue,
        unit: unit ?? this.unit,
        allowOverflow: allowOverflow ?? this.allowOverflow,
        periodDays: periodDays ?? this.periodDays,
      );

  Map<String, dynamic> toJson() => {
        'currentValue': currentValue,
        'targetValue': targetValue,
        'unit': unit,
        'allowOverflow': allowOverflow,
        'periodDays': periodDays,
      };

  factory GoalMetricConfig.fromJson(Map<String, dynamic> j) => GoalMetricConfig(
        currentValue: (j['currentValue'] as num?)?.toDouble() ?? 0,
        targetValue: (j['targetValue'] as num?)?.toDouble() ?? 100,
        unit: j['unit'] as String? ?? '%',
        allowOverflow: j['allowOverflow'] as bool? ?? false,
        periodDays: j['periodDays'] as int? ?? 7,
      );
}

class WeightedMilestone {
  const WeightedMilestone({
    required this.id,
    required this.title,
    this.description = '',
    this.deadline = '',
    this.weight = 1,
    this.done = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final String description;
  final String deadline;
  final double weight;
  final bool done;
  final String? completedAt;

  WeightedMilestone copyWith({
    String? title,
    String? description,
    String? deadline,
    double? weight,
    bool? done,
    String? completedAt,
  }) =>
      WeightedMilestone(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        deadline: deadline ?? this.deadline,
        weight: weight ?? this.weight,
        done: done ?? this.done,
        completedAt: completedAt ?? this.completedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'deadline': deadline,
        'weight': weight,
        'done': done,
        'completedAt': completedAt,
      };

  factory WeightedMilestone.fromJson(Map<String, dynamic> j) => WeightedMilestone(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        description: j['description'] as String? ?? '',
        deadline: j['deadline'] as String? ?? '',
        weight: (j['weight'] as num?)?.toDouble() ?? 1,
        done: j['done'] as bool? ?? false,
        completedAt: j['completedAt'] as String?,
      );
}

// ---------------------------------------------------------------------------
// 3. Projects
// ---------------------------------------------------------------------------

class ProjectRecord {
  const ProjectRecord({
    required this.id,
    required this.title,
    this.description = '',
    this.parentGoalId,
    this.lifeAreaId,
    this.startDate = '',
    this.endDate = '',
    this.status = GoalStatus.active,
    this.priority = 'medium',
    this.milestones = const [],
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String description;
  final String? parentGoalId;
  final String? lifeAreaId;
  final String startDate;
  final String endDate;
  final GoalStatus status;
  final String priority;
  final List<WeightedMilestone> milestones;
  final String notes;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;

  ProjectRecord copyWith({
    String? title,
    String? description,
    String? parentGoalId,
    String? lifeAreaId,
    String? startDate,
    String? endDate,
    GoalStatus? status,
    String? priority,
    List<WeightedMilestone>? milestones,
    String? notes,
    String? updatedAt,
    String? deletedAt,
  }) =>
      ProjectRecord(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        parentGoalId: parentGoalId ?? this.parentGoalId,
        lifeAreaId: lifeAreaId ?? this.lifeAreaId,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        milestones: milestones ?? this.milestones,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'parentGoalId': parentGoalId,
        'lifeAreaId': lifeAreaId,
        'startDate': startDate,
        'endDate': endDate,
        'status': status.name,
        'priority': priority,
        'milestones': milestones.map((m) => m.toJson()).toList(),
        'notes': notes,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
      };

  factory ProjectRecord.fromJson(Map<String, dynamic> j) => ProjectRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        description: j['description'] as String? ?? '',
        parentGoalId: j['parentGoalId'] as String?,
        lifeAreaId: j['lifeAreaId'] as String?,
        startDate: j['startDate'] as String? ?? '',
        endDate: j['endDate'] as String? ?? '',
        status: GoalStatus.fromName(j['status'] as String?),
        priority: j['priority'] as String? ?? 'medium',
        milestones: (j['milestones'] as List<dynamic>? ?? [])
            .map((e) => WeightedMilestone.fromJson(e as Map<String, dynamic>))
            .toList(),
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
        updatedAt: j['updatedAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
      );
}

// ---------------------------------------------------------------------------
// 4. Progress Logs, History, Relations (Dependencies)
// ---------------------------------------------------------------------------

class ProgressLogRecord {
  const ProgressLogRecord({
    required this.id,
    required this.entityType, // 'goal' | 'project'
    required this.entityId,
    required this.previousProgress,
    required this.newProgress,
    this.valueSnapshot,
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final int previousProgress;
  final int newProgress;
  final double? valueSnapshot;
  final String note;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'entityType': entityType,
        'entityId': entityId,
        'previousProgress': previousProgress,
        'newProgress': newProgress,
        'valueSnapshot': valueSnapshot,
        'note': note,
        'createdAt': createdAt,
      };

  factory ProgressLogRecord.fromJson(Map<String, dynamic> j) => ProgressLogRecord(
        id: j['id'] as String,
        entityType: j['entityType'] as String? ?? 'goal',
        entityId: j['entityId'] as String? ?? '',
        previousProgress: j['previousProgress'] as int? ?? 0,
        newProgress: j['newProgress'] as int? ?? 0,
        valueSnapshot: (j['valueSnapshot'] as num?)?.toDouble(),
        note: j['note'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
      );
}

class GoalHistoryEvent {
  const GoalHistoryEvent({
    required this.id,
    required this.goalId,
    required this.eventType, // created|status|deadline|progress|priority|postpone|completed|archived
    required this.summary,
    required this.timestamp,
  });

  final String id;
  final String goalId;
  final String eventType;
  final String summary;
  final String timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'goalId': goalId,
        'eventType': eventType,
        'summary': summary,
        'timestamp': timestamp,
      };

  factory GoalHistoryEvent.fromJson(Map<String, dynamic> j) => GoalHistoryEvent(
        id: j['id'] as String,
        goalId: j['goalId'] as String? ?? '',
        eventType: j['eventType'] as String? ?? 'progress',
        summary: j['summary'] as String? ?? '',
        timestamp: j['timestamp'] as String? ?? '',
      );
}

class GoalRelationRecord {
  const GoalRelationRecord({
    required this.id,
    required this.sourceId,
    required this.targetId,
    this.relationType = 'dependsOn',
    required this.createdAt,
  });

  final String id;
  final String sourceId; // depends on targetId
  final String targetId;
  final String relationType;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'targetId': targetId,
        'relationType': relationType,
        'createdAt': createdAt,
      };

  factory GoalRelationRecord.fromJson(Map<String, dynamic> j) => GoalRelationRecord(
        id: j['id'] as String,
        sourceId: j['sourceId'] as String? ?? '',
        targetId: j['targetId'] as String? ?? '',
        relationType: j['relationType'] as String? ?? 'dependsOn',
        createdAt: j['createdAt'] as String? ?? '',
      );
}

// ---------------------------------------------------------------------------
// 5. Reviews & Personal Journal
// ---------------------------------------------------------------------------

class ReviewRecord {
  const ReviewRecord({
    required this.id,
    required this.periodType, // daily|weekly|monthly|yearly
    required this.periodKey, // e.g. 2026-12-27 | 2026-W52 | 2026-12 | 2026
    this.wins = '',
    this.challenges = '',
    this.lessons = '',
    this.nextPriorities = '',
    this.notes = '',
    required this.createdAt,
  });

  final String id;
  final String periodType;
  final String periodKey;
  final String wins;
  final String challenges;
  final String lessons;
  final String nextPriorities;
  final String notes;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'periodType': periodType,
        'periodKey': periodKey,
        'wins': wins,
        'challenges': challenges,
        'lessons': lessons,
        'nextPriorities': nextPriorities,
        'notes': notes,
        'createdAt': createdAt,
      };

  factory ReviewRecord.fromJson(Map<String, dynamic> j) => ReviewRecord(
        id: j['id'] as String,
        periodType: j['periodType'] as String? ?? 'weekly',
        periodKey: j['periodKey'] as String? ?? '',
        wins: j['wins'] as String? ?? '',
        challenges: j['challenges'] as String? ?? '',
        lessons: j['lessons'] as String? ?? '',
        nextPriorities: j['nextPriorities'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
      );
}

class JournalEntryRecord {
  const JournalEntryRecord({
    required this.id,
    required this.date,
    required this.title,
    required this.body,
    this.lifeAreaId,
    this.goalId,
    this.projectId,
    required this.createdAt,
    this.deletedAt,
  });

  final String id;
  final String date;
  final String title;
  final String body;
  final String? lifeAreaId;
  final String? goalId;
  final String? projectId;
  final String createdAt;
  final String? deletedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'body': body,
        'lifeAreaId': lifeAreaId,
        'goalId': goalId,
        'projectId': projectId,
        'createdAt': createdAt,
        'deletedAt': deletedAt,
      };

  factory JournalEntryRecord.fromJson(Map<String, dynamic> j) => JournalEntryRecord(
        id: j['id'] as String,
        date: j['date'] as String? ?? '',
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        lifeAreaId: j['lifeAreaId'] as String?,
        goalId: j['goalId'] as String?,
        projectId: j['projectId'] as String?,
        createdAt: j['createdAt'] as String? ?? '',
        deletedAt: j['deletedAt'] as String?,
      );
}

// ---------------------------------------------------------------------------
// 6. Goal Templates & Vision Board
// ---------------------------------------------------------------------------

class GoalTemplateRecord {
  const GoalTemplateRecord({
    required this.id,
    required this.title,
    required this.titleAr,
    this.description = '',
    required this.lifeAreaId,
    this.type = GoalType.numeric,
    this.defaultTarget = 100,
    this.unit = '%',
    this.defaultMilestones = const [],
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String titleAr;
  final String description;
  final String lifeAreaId;
  final GoalType type;
  final double defaultTarget;
  final String unit;
  final List<String> defaultMilestones;
  final bool isCustom;

  String displayTitle(bool isAr) => isAr ? (titleAr.isNotEmpty ? titleAr : title) : title;

  static List<GoalTemplateRecord> defaults() => [
        const GoalTemplateRecord(
          id: 'tpl_save_100k',
          title: 'Save 100,000 EGP',
          titleAr: 'ادخار 100,000 جنيه',
          lifeAreaId: 'area_finance',
          type: GoalType.numeric,
          defaultTarget: 100000,
          unit: 'EGP',
        ),
        const GoalTemplateRecord(
          id: 'tpl_english_b2',
          title: 'Reach English B2',
          titleAr: 'الوصول لمستوى B2 في الإنجليزي',
          lifeAreaId: 'area_learning',
          type: GoalType.milestone,
          defaultTarget: 100,
          unit: '%',
          defaultMilestones: ['A2 Review', 'B1 Fluency', 'Listening Practice', 'B2 Exam Mock'],
        ),
        const GoalTemplateRecord(
          id: 'tpl_exercise',
          title: 'Exercise 4x Weekly',
          titleAr: 'التمرين 4 مرات أسبوعياً',
          lifeAreaId: 'area_health',
          type: GoalType.frequency,
          defaultTarget: 4,
          unit: 'sessions',
        ),
        const GoalTemplateRecord(
          id: 'tpl_read_12',
          title: 'Read 12 Books This Year',
          titleAr: 'قراءة 12 كتاب هذا العام',
          lifeAreaId: 'area_personal',
          type: GoalType.numeric,
          defaultTarget: 12,
          unit: 'books',
        ),
        const GoalTemplateRecord(
          id: 'tpl_quran',
          title: 'Daily Quran Reading',
          titleAr: 'ورد قرآن يومي منتظم',
          lifeAreaId: 'area_religion',
          type: GoalType.duration,
          defaultTarget: 30,
          unit: 'min/day',
        ),
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'titleAr': titleAr,
        'description': description,
        'lifeAreaId': lifeAreaId,
        'type': type.name,
        'defaultTarget': defaultTarget,
        'unit': unit,
        'defaultMilestones': defaultMilestones,
        'isCustom': isCustom,
      };

  factory GoalTemplateRecord.fromJson(Map<String, dynamic> j) => GoalTemplateRecord(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        titleAr: j['titleAr'] as String? ?? (j['title'] as String? ?? ''),
        description: j['description'] as String? ?? '',
        lifeAreaId: j['lifeAreaId'] as String? ?? 'area_personal',
        type: GoalType.fromName(j['type'] as String?),
        defaultTarget: (j['defaultTarget'] as num?)?.toDouble() ?? 100,
        unit: j['unit'] as String? ?? '%',
        defaultMilestones: (j['defaultMilestones'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        isCustom: j['isCustom'] as bool? ?? false,
      );
}

class VisionBoardItem {
  const VisionBoardItem({
    required this.id,
    required this.title,
    this.caption = '',
    this.colorHex = '#2DD4BF',
    this.linkedGoalId,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String caption;
  final String colorHex;
  final String? linkedGoalId;
  final String createdAt;

  Color get color {
    final cleaned = colorHex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final v = int.tryParse('FF$cleaned', radix: 16);
      if (v != null) return Color(v);
    }
    return const Color(0xFF2DD4BF);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'caption': caption,
        'colorHex': colorHex,
        'linkedGoalId': linkedGoalId,
        'createdAt': createdAt,
      };

  factory VisionBoardItem.fromJson(Map<String, dynamic> j) => VisionBoardItem(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        caption: j['caption'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#2DD4BF',
        linkedGoalId: j['linkedGoalId'] as String?,
        createdAt: j['createdAt'] as String? ?? '',
      );
}
