import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SafFolderInfo {
  const SafFolderInfo({required this.uri, required this.name});
  final String uri;
  final String name;
}

/// Thin Web-safe wrapper around the native Android SAF folder picker & reader.
/// Reads `my_finance_summary.json`, `habits360_summary.json`, and `cardmemo_summary.json`
/// from the user-selected `Do7aHubSync` folder with 0 KB data usage.
class SafSyncService {
  const SafSyncService._();

  static const _channel = MethodChannel('com.do7a.hub/saf_sync');

  static bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<SafFolderInfo?> getSavedFolder() async {
    if (!isSupported) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getSavedFolder');
      if (res == null) return null;
      return SafFolderInfo(
        uri: (res['uri'] ?? '').toString(),
        name: (res['name'] ?? 'Do7aHubSync').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<SafFolderInfo?> pickFolder() async {
    if (!isSupported) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('pickFolder');
      if (res == null) return null;
      return SafFolderInfo(
        uri: (res['uri'] ?? '').toString(),
        name: (res['name'] ?? 'Do7aHubSync').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String>> readSummaries() async {
    if (!isSupported) return const {};
    try {
      final res = await _channel.invokeMapMethod<String, String>('readSummaries');
      return res ?? const {};
    } catch (_) {
      return const {};
    }
  }

  static Future<void> clearFolder() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('clearFolder');
    } catch (_) {}
  }

  static Future<bool> launchApp(String packageName, {String keyword = ''}) async {
    if (!isSupported || (packageName.trim().isEmpty && keyword.trim().isEmpty)) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('launchApp', {
        'packageName': packageName.trim(),
        'keyword': keyword.trim(),
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> updateHomeWidget({
    required String title,
    required int streakDays,
    required int todayPct,
    required String netBalance,
    required String updatedLabel,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('updateWidget', {
        'title': title,
        'streakDays': streakDays,
        'todayPct': todayPct,
        'netBalance': netBalance,
        'updatedLabel': updatedLabel,
      });
    } catch (_) {}
  }

  static Future<String?> consumeInitialShortcut() async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<String>('consumeShortcutAction');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> writeBackup(String fileName, String content) async {
    if (!isSupported || content.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('writeBackupFile', {
        'fileName': fileName,
        'content': content,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
