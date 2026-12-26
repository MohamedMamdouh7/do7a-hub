import 'dart:convert';
import '../models/models.dart';
import '../utils/money.dart';

class ImportResult {
  const ImportResult({
    this.habitsAdded = 0,
    this.habitLogsAdded = 0,
    this.tasksAdded = 0,
    this.transactionsAdded = 0,
    this.error,
  });

  final int habitsAdded;
  final int habitLogsAdded;
  final int tasksAdded;
  final int transactionsAdded;
  final String? error;

  bool get ok => error == null;
  int get total => habitsAdded + habitLogsAdded + tasksAdded + transactionsAdded;
}

/// Bridge for importing backups exported by sibling apps:
/// 1. Habit360-Personal (`habits`, `logs` with -2=skip/freeze, >0=done, `todos`)
/// 2. Do7a Finance / generic Finance JSON or CSV (`date,type,amount,category,title`)
class ExternalAppBridge {
  const ExternalAppBridge._();

  static ({
    List<HabitRecord> habits,
    List<HabitLogRecord> logs,
    List<TaskRecord> tasks,
    String? error,
  }) parseHabit360Backup(String rawJson, String deviceId) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return (habits: [], logs: [], tasks: [], error: 'Expected JSON object from Habit360.');
      }

      final now = DateTime.now().toIso8601String();
      final habits = <HabitRecord>[];
      final logs = <HabitLogRecord>[];
      final tasks = <TaskRecord>[];

      final rawHabits = decoded['habits'] as List<dynamic>? ?? [];
      final idMap = <String, String>{};
      for (final h in rawHabits) {
        if (h is! Map<String, dynamic>) continue;
        final origId = h['id']?.toString() ?? '';
        final title = (h['title'] ?? h['name'] ?? '').toString().trim();
        if (title.isEmpty) continue;
        final newId = origId.isNotEmpty ? 'h360_$origId' : 'h360_${habits.length}_${DateTime.now().microsecondsSinceEpoch}';
        idMap[origId] = newId;
        habits.add(HabitRecord(
          id: newId,
          title: title,
          category: (h['category'] ?? 'Health').toString(),
          targetPerWeek: (h['targetPerWeek'] as num?)?.toInt() ?? 7,
          reminderTime: (h['reminderTime'] ?? '').toString(),
          notes: (h['notes'] ?? '').toString(),
          createdAt: now,
          updatedAt: now,
          deviceId: deviceId,
        ));
      }

      final rawLogs = decoded['logs'] as Map<String, dynamic>? ?? {};
      for (final entry in rawLogs.entries) {
        final mappedHabitId = idMap[entry.key] ?? 'h360_${entry.key}';
        final dayMap = entry.value;
        if (dayMap is! Map<String, dynamic>) continue;
        for (final dayEntry in dayMap.entries) {
          final date = dayEntry.key;
          final val = (dayEntry.value as num?)?.toInt() ?? 0;
          if (val == -2) {
            logs.add(HabitLogRecord(
              id: 'h360log_${mappedHabitId}_$date',
              habitId: mappedHabitId,
              date: date,
              status: 'skip',
              createdAt: now,
              updatedAt: now,
              deviceId: deviceId,
            ));
          } else if (val > 0) {
            logs.add(HabitLogRecord(
              id: 'h360log_${mappedHabitId}_$date',
              habitId: mappedHabitId,
              date: date,
              status: 'done',
              createdAt: now,
              updatedAt: now,
              deviceId: deviceId,
            ));
          }
        }
      }

      final rawTodos = decoded['todos'] as List<dynamic>? ?? [];
      for (var i = 0; i < rawTodos.length; i++) {
        final td = rawTodos[i];
        if (td is! Map<String, dynamic>) continue;
        final title = (td['title'] ?? td['text'] ?? '').toString().trim();
        if (title.isEmpty) continue;
        final done = td['completed'] as bool? ?? td['done'] as bool? ?? false;
        final origId = td['id']?.toString() ?? '$i';
        tasks.add(TaskRecord(
          id: 'h360todo_$origId',
          title: title,
          dueDate: (td['dueDate'] ?? DateUtil.todayISO()).toString(),
          category: 'Habit360',
          completed: done,
          completedAt: done ? now : null,
          createdAt: now,
          updatedAt: now,
          deviceId: deviceId,
        ));
      }

      return (habits: habits, logs: logs, tasks: tasks, error: null);
    } catch (e) {
      return (habits: [], logs: [], tasks: [], error: 'Invalid Habit360 JSON: $e');
    }
  }

  /// Parses either JSON (array or `{transactions: [...]}`) or CSV (`date,type,amount,category,title`)
  /// from Do7a Finance or any personal finance app.
  static ({List<TransactionRecord> transactions, String? error}) parseFinanceImport(
    String raw, {
    required String currency,
    required String deviceId,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return (transactions: [], error: 'Empty input.');
    }

    final now = DateTime.now().toIso8601String();
    final results = <TransactionRecord>[];

    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        final list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                ? (decoded['transactions'] as List<dynamic>? ??
                    decoded['entries'] as List<dynamic>? ??
                    decoded['items'] as List<dynamic>? ??
                    (decoded['data'] is Map ? (decoded['data']['transactions'] as List<dynamic>? ?? []) : []))
                : <dynamic>[]);

        for (var i = 0; i < list.length; i++) {
          final item = list[i];
          if (item is! Map<String, dynamic>) continue;
          final rawType = (item['type'] ?? 'expense').toString().toLowerCase();
          final type = (rawType.contains('inc') || rawType.contains('credit') || rawType == 'دخل') ? 'income' : 'expense';
          final amountMinor = _extractMinor(item);
          if (amountMinor <= 0) continue;
          final title = (item['title'] ?? item['description'] ?? item['note'] ?? item['name'] ?? 'Imported').toString();
          final category = (item['category'] ?? 'General').toString();
          final dateRaw = (item['date'] ?? DateUtil.todayISO()).toString();
          final date = dateRaw.length >= 10 ? dateRaw.substring(0, 10) : DateUtil.todayISO();
          final id = item['id'] != null ? 'fin_${item['id']}' : 'fin_${DateTime.now().microsecondsSinceEpoch}_$i';
          results.add(TransactionRecord(
            id: id,
            type: type,
            amountMinor: amountMinor,
            currency: (item['currency'] ?? currency).toString(),
            category: category,
            title: title,
            date: date,
            notes: (item['notes'] ?? '').toString(),
            createdAt: now,
            updatedAt: now,
            deviceId: deviceId,
          ));
        }
        return (transactions: results, error: results.isEmpty ? 'No valid transactions found in JSON.' : null);
      } catch (e) {
        return (transactions: [], error: 'Invalid Finance JSON: $e');
      }
    }

    // CSV mode: expects header or rows `date,type,amount,category,title`
    final lines = const LineSplitter().convert(trimmed).where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return (transactions: [], error: 'No CSV rows found.');
    final startIdx = lines.first.toLowerCase().contains('date') || lines.first.toLowerCase().contains('amount') ? 1 : 0;
    for (var i = startIdx; i < lines.length; i++) {
      final cols = _splitCsvLine(lines[i]);
      if (cols.length < 3) continue;
      final date = cols[0].trim().length >= 10 ? cols[0].trim().substring(0, 10) : DateUtil.todayISO();
      final rawType = cols[1].trim().toLowerCase();
      final type = (rawType.contains('inc') || rawType.contains('credit') || rawType == 'دخل') ? 'income' : 'expense';
      int minor = 0;
      try {
        minor = Money.parseMajorToMinor(cols[2].trim()).abs();
      } catch (_) {
        continue;
      }
      if (minor <= 0) continue;
      final category = cols.length > 3 && cols[3].trim().isNotEmpty ? cols[3].trim() : 'General';
      final title = cols.length > 4 && cols[4].trim().isNotEmpty ? cols[4].trim() : category;
      results.add(TransactionRecord(
        id: 'csv_${DateTime.now().microsecondsSinceEpoch}_$i',
        type: type,
        amountMinor: minor,
        currency: currency,
        category: category,
        title: title,
        date: date,
        createdAt: now,
        updatedAt: now,
        deviceId: deviceId,
      ));
    }
    return (transactions: results, error: results.isEmpty ? 'No valid CSV rows parsed.' : null);
  }

  static int _extractMinor(Map<String, dynamic> item) {
    if (item['amountMinor'] is num) return (item['amountMinor'] as num).toInt().abs();
    if (item['amount_minor'] is num) return (item['amount_minor'] as num).toInt().abs();
    if (item['amountCents'] is num) return (item['amountCents'] as num).toInt().abs();
    final amt = item['amount'];
    if (amt is num) return (amt * 100).round().abs();
    if (amt is String) {
      try {
        return Money.parseMajorToMinor(amt).abs();
      } catch (_) {}
    }
    return 0;
  }

  static List<String> _splitCsvLine(String line) {
    final out = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        out.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    out.add(buf.toString());
    return out;
  }

  static String toFinanceCsv(List<TransactionRecord> transactions) {
    final buf = StringBuffer('date,type,amount,currency,category,title,notes\n');
    String esc(String s) => '"${s.replaceAll('"', '""')}"';
    for (final tx in transactions) {
      buf.writeln(
        '${tx.date},${tx.type},${Money.minorToInput(tx.amountMinor)},${tx.currency},${esc(tx.category)},${esc(tx.title)},${esc(tx.notes)}',
      );
    }
    return buf.toString();
  }
}
