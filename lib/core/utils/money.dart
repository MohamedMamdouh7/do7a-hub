import 'package:intl/intl.dart';

/// Exact integer minor-unit (piastres/cents) financial arithmetic.
/// Never uses floating-point math for totals, balances, or budgets.
class Money {
  const Money._();

  static int parseMajorToMinor(String input) {
    final cleaned = input.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return 0;
    final negative = cleaned.startsWith('-');
    final unsigned = negative ? cleaned.substring(1) : cleaned;
    final reg = RegExp(r'^\d+(\.\d{0,2})?$');
    if (!reg.hasMatch(unsigned)) {
      throw const FormatException('Invalid amount');
    }
    final parts = unsigned.split('.');
    final whole = int.parse(parts[0]);
    final fracStr = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    final frac = int.parse(fracStr);
    final minor = whole * 100 + frac;
    return negative ? -minor : minor;
  }

  static String formatMinor(
    int minor, {
    String currency = 'EGP',
    bool privacyHidden = false,
  }) {
    if (privacyHidden) return '•••• $currency';
    final negative = minor < 0;
    final abs = minor.abs();
    final whole = abs ~/ 100;
    final frac = abs % 100;
    final formattedWhole = NumberFormat('#,##0', 'en_US').format(whole);
    final formattedFrac = frac.toString().padLeft(2, '0');
    final sign = negative ? '-' : '';
    return '$sign$formattedWhole.$formattedFrac $currency';
  }

  static String minorToInput(int minor) {
    final negative = minor < 0;
    final abs = minor.abs();
    final whole = abs ~/ 100;
    final frac = (abs % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}$whole.$frac';
  }

  static int percentMinor(int part, int total) {
    if (total <= 0) return 0;
    return ((part * 100) / total).round();
  }
}

class DateUtil {
  const DateUtil._();

  static String todayISO() => toISO(DateTime.now());

  static String toISO(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String currentMonthISO() => todayISO().substring(0, 7);

  static String addDaysISO(String iso, int delta) {
    final dt = DateTime.parse(iso);
    return toISO(DateTime(dt.year, dt.month, dt.day + delta));
  }

  static String addMonthsISO(String monthIso, int delta) {
    final parts = monthIso.split('-').map(int.parse).toList();
    final dt = DateTime(parts[0], parts[1] + delta, 1);
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
  }

  static int daysInMonth(String monthIso) {
    final parts = monthIso.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1] + 1, 0).day;
  }

  static int daysRemainingInMonth(String monthIso) {
    final currentMonth = currentMonthISO();
    final total = daysInMonth(monthIso);
    if (monthIso.compareTo(currentMonth) > 0) return total;
    if (monthIso.compareTo(currentMonth) < 0) return 0;
    final day = DateTime.now().day;
    return (total - day + 1).clamp(1, total);
  }

  static String formatMonthLabel(String monthIso, bool isAr) {
    final parts = monthIso.split('-').map(int.parse).toList();
    final dt = DateTime(parts[0], parts[1], 1);
    return DateFormat('MMM yyyy', isAr ? 'ar' : 'en').format(dt);
  }

  static String shortWeekday(String iso, bool isAr) {
    final dt = DateTime.parse(iso);
    return DateFormat('E', isAr ? 'ar' : 'en').format(dt);
  }

  static int daysBetween(String fromIso, String toIso) {
    final a = DateTime.parse(fromIso);
    final b = DateTime.parse(toIso);
    return DateTime(b.year, b.month, b.day).difference(DateTime(a.year, a.month, a.day)).inDays;
  }
}
