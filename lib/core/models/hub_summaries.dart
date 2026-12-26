import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Deterministic SHA-256 helper for summary fields (excluding `updatedAt`).
String computeSummaryHash(Map<String, dynamic> fields) {
  final sortedKeys = fields.keys.toList()..sort();
  final canonical = {for (final k in sortedKeys) k: fields[k]};
  return sha256.convert(utf8.encode(jsonEncode(canonical))).toString();
}

/// Contract v1: `my_finance_summary.json`
class MyFinanceSummary {
  const MyFinanceSummary({
    required this.updatedAt,
    required this.hash,
    required this.month,
    required this.currency,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.netBalanceMinor,
    required this.savingsRatePct,
    required this.upcomingBillsCount,
  });

  final String updatedAt;
  final String hash;
  final String month;
  final String currency;
  final int incomeMinor;
  final int expenseMinor;
  final int netBalanceMinor;
  final int savingsRatePct;
  final int upcomingBillsCount;

  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'app': 'my_finance',
        'updatedAt': updatedAt,
        'hash': hash,
        'month': month,
        'currency': currency,
        'incomeMinor': incomeMinor,
        'expenseMinor': expenseMinor,
        'netBalanceMinor': netBalanceMinor,
        'savingsRatePct': savingsRatePct,
        'upcomingBillsCount': upcomingBillsCount,
      };

  factory MyFinanceSummary.fromJson(Map<String, dynamic> j) {
    final fields = <String, dynamic>{
      'month': (j['month'] ?? '').toString(),
      'currency': (j['currency'] ?? 'EGP').toString(),
      'incomeMinor': (j['incomeMinor'] as num?)?.toInt() ?? 0,
      'expenseMinor': (j['expenseMinor'] as num?)?.toInt() ?? 0,
      'netBalanceMinor': (j['netBalanceMinor'] as num?)?.toInt() ?? 0,
      'savingsRatePct': (j['savingsRatePct'] as num?)?.toInt() ?? 0,
      'upcomingBillsCount': (j['upcomingBillsCount'] as num?)?.toInt() ?? 0,
    };
    return MyFinanceSummary(
      updatedAt: (j['updatedAt'] ?? DateTime.now().toIso8601String()).toString(),
      hash: (j['hash']?.toString().isNotEmpty ?? false)
          ? j['hash'].toString()
          : computeSummaryHash(fields),
      month: fields['month'] as String,
      currency: fields['currency'] as String,
      incomeMinor: fields['incomeMinor'] as int,
      expenseMinor: fields['expenseMinor'] as int,
      netBalanceMinor: fields['netBalanceMinor'] as int,
      savingsRatePct: fields['savingsRatePct'] as int,
      upcomingBillsCount: fields['upcomingBillsCount'] as int,
    );
  }
}

/// Contract v1: `habits360_summary.json`
class Habits360Summary {
  const Habits360Summary({
    required this.updatedAt,
    required this.hash,
    required this.date,
    required this.totalHabits,
    required this.doneToday,
    required this.skippedToday,
    required this.completionPct,
    required this.bestStreak,
  });

  final String updatedAt;
  final String hash;
  final String date;
  final int totalHabits;
  final int doneToday;
  final int skippedToday;
  final int completionPct;
  final int bestStreak;

  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'app': 'habits360',
        'updatedAt': updatedAt,
        'hash': hash,
        'date': date,
        'totalHabits': totalHabits,
        'doneToday': doneToday,
        'skippedToday': skippedToday,
        'completionPct': completionPct,
        'bestStreak': bestStreak,
      };

  factory Habits360Summary.fromJson(Map<String, dynamic> j) {
    final fields = <String, dynamic>{
      'date': (j['date'] ?? '').toString(),
      'totalHabits': (j['totalHabits'] as num?)?.toInt() ?? 0,
      'doneToday': (j['doneToday'] as num?)?.toInt() ?? 0,
      'skippedToday': (j['skippedToday'] as num?)?.toInt() ?? 0,
      'completionPct': (j['completionPct'] as num?)?.toInt() ?? 0,
      'bestStreak': (j['bestStreak'] as num?)?.toInt() ?? 0,
    };
    return Habits360Summary(
      updatedAt: (j['updatedAt'] ?? DateTime.now().toIso8601String()).toString(),
      hash: (j['hash']?.toString().isNotEmpty ?? false)
          ? j['hash'].toString()
          : computeSummaryHash(fields),
      date: fields['date'] as String,
      totalHabits: fields['totalHabits'] as int,
      doneToday: fields['doneToday'] as int,
      skippedToday: fields['skippedToday'] as int,
      completionPct: fields['completionPct'] as int,
      bestStreak: fields['bestStreak'] as int,
    );
  }
}

/// Contract v1: `cardmemo_summary.json`
class CardMemoSummary {
  const CardMemoSummary({
    required this.updatedAt,
    required this.hash,
    required this.date,
    required this.wordsToday,
    required this.videosToday,
    required this.grammarToday,
    required this.reviewMinutesToday,
    required this.weeklyTotalItems,
  });

  final String updatedAt;
  final String hash;
  final String date;
  final int wordsToday;
  final int videosToday;
  final int grammarToday;
  final int reviewMinutesToday;
  final int weeklyTotalItems;

  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'app': 'cardmemo',
        'updatedAt': updatedAt,
        'hash': hash,
        'date': date,
        'wordsToday': wordsToday,
        'videosToday': videosToday,
        'grammarToday': grammarToday,
        'reviewMinutesToday': reviewMinutesToday,
        'weeklyTotalItems': weeklyTotalItems,
      };

  factory CardMemoSummary.fromJson(Map<String, dynamic> j) {
    final fields = <String, dynamic>{
      'date': (j['date'] ?? '').toString(),
      'wordsToday': (j['wordsToday'] as num?)?.toInt() ?? 0,
      'videosToday': (j['videosToday'] as num?)?.toInt() ?? 0,
      'grammarToday': (j['grammarToday'] as num?)?.toInt() ?? 0,
      'reviewMinutesToday': (j['reviewMinutesToday'] as num?)?.toInt() ?? 0,
      'weeklyTotalItems': (j['weeklyTotalItems'] as num?)?.toInt() ?? 0,
    };
    return CardMemoSummary(
      updatedAt: (j['updatedAt'] ?? DateTime.now().toIso8601String()).toString(),
      hash: (j['hash']?.toString().isNotEmpty ?? false)
          ? j['hash'].toString()
          : computeSummaryHash(fields),
      date: fields['date'] as String,
      wordsToday: fields['wordsToday'] as int,
      videosToday: fields['videosToday'] as int,
      grammarToday: fields['grammarToday'] as int,
      reviewMinutesToday: fields['reviewMinutesToday'] as int,
      weeklyTotalItems: fields['weeklyTotalItems'] as int,
    );
  }
}

/// Contract v1: `do7a_knowledge_summary.json`
class Do7aKnowledgeSummary {
  const Do7aKnowledgeSummary({
    required this.updatedAt,
    required this.hash,
    required this.date,
    required this.totalNotes,
    required this.notesToday,
    required this.tracksCount,
    required this.dueCards,
    required this.studyMinutesToday,
  });

  final String updatedAt;
  final String hash;
  final String date;
  final int totalNotes;
  final int notesToday;
  final int tracksCount;
  final int dueCards;
  final int studyMinutesToday;

  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'app': 'do7a_knowledge',
        'updatedAt': updatedAt,
        'hash': hash,
        'date': date,
        'totalNotes': totalNotes,
        'notesToday': notesToday,
        'tracksCount': tracksCount,
        'dueCards': dueCards,
        'studyMinutesToday': studyMinutesToday,
      };

  factory Do7aKnowledgeSummary.fromJson(Map<String, dynamic> j) {
    final fields = <String, dynamic>{
      'date': (j['date'] ?? '').toString(),
      'totalNotes': (j['totalNotes'] as num?)?.toInt() ?? 0,
      'notesToday': (j['notesToday'] as num?)?.toInt() ?? 0,
      'tracksCount': (j['tracksCount'] as num?)?.toInt() ?? 0,
      'dueCards': (j['dueCards'] as num?)?.toInt() ?? 0,
      'studyMinutesToday': (j['studyMinutesToday'] as num?)?.toInt() ?? 0,
    };
    return Do7aKnowledgeSummary(
      updatedAt: (j['updatedAt'] ?? DateTime.now().toIso8601String()).toString(),
      hash: (j['hash']?.toString().isNotEmpty ?? false)
          ? j['hash'].toString()
          : computeSummaryHash(fields),
      date: fields['date'] as String,
      totalNotes: fields['totalNotes'] as int,
      notesToday: fields['notesToday'] as int,
      tracksCount: fields['tracksCount'] as int,
      dueCards: fields['dueCards'] as int,
      studyMinutesToday: fields['studyMinutesToday'] as int,
    );
  }
}

class SummaryApplyResult {
  const SummaryApplyResult({
    required this.status, // updated | unchanged | invalid
    this.app,
    this.message,
  });

  final String status;
  final String? app;
  final String? message;

  bool get isOk => status != 'invalid';
}

/// Lightweight daily snapshot recorded whenever a sibling app sends updated stats (kept up to 30 days).
class HubDailySnapshot {
  const HubDailySnapshot({
    required this.date,
    this.financeNetMinor,
    this.habitsCompletionPct,
    this.cardMemoWords,
    this.knowledgeNotes,
  });

  final String date; // YYYY-MM-DD
  final int? financeNetMinor;
  final int? habitsCompletionPct;
  final int? cardMemoWords;
  final int? knowledgeNotes;

  HubDailySnapshot copyWith({
    int? financeNetMinor,
    int? habitsCompletionPct,
    int? cardMemoWords,
    int? knowledgeNotes,
  }) =>
      HubDailySnapshot(
        date: date,
        financeNetMinor: financeNetMinor ?? this.financeNetMinor,
        habitsCompletionPct: habitsCompletionPct ?? this.habitsCompletionPct,
        cardMemoWords: cardMemoWords ?? this.cardMemoWords,
        knowledgeNotes: knowledgeNotes ?? this.knowledgeNotes,
      );

  Map<String, dynamic> toJson() => {
        'date': date,
        'financeNetMinor': financeNetMinor,
        'habitsCompletionPct': habitsCompletionPct,
        'cardMemoWords': cardMemoWords,
        'knowledgeNotes': knowledgeNotes,
      };

  factory HubDailySnapshot.fromJson(Map<String, dynamic> j) => HubDailySnapshot(
        date: (j['date'] ?? '').toString(),
        financeNetMinor: (j['financeNetMinor'] as num?)?.toInt(),
        habitsCompletionPct: (j['habitsCompletionPct'] as num?)?.toInt(),
        cardMemoWords: (j['cardMemoWords'] as num?)?.toInt(),
        knowledgeNotes: (j['knowledgeNotes'] as num?)?.toInt(),
      );
}


