import '../models/models.dart';
import 'money.dart';

class ResolvedRecurringItem {
  const ResolvedRecurringItem({
    required this.seriesId,
    required this.ruleId,
    required this.type,
    required this.title,
    required this.category,
    required this.currency,
    required this.dayOfMonth,
    required this.amountMinor,
    required this.baseAmountMinor,
    required this.effectiveFromMonth,
    required this.endMonth,
    required this.skipped,
    required this.paid,
    required this.isOverridden,
  });

  final String seriesId;
  final String ruleId;
  final String type;
  final String title;
  final String category;
  final String currency;
  final int dayOfMonth;
  final int amountMinor;
  final int baseAmountMinor;
  final String effectiveFromMonth;
  final String? endMonth;
  final bool skipped;
  final bool paid;
  final bool isOverridden;
}

class MonthFinanceSummary {
  const MonthFinanceSummary({
    required this.month,
    required this.variableIncomeMinor,
    required this.fixedIncomeMinor,
    required this.totalIncomeMinor,
    required this.variableExpenseMinor,
    required this.fixedExpenseMinor,
    required this.totalExpenseMinor,
    required this.netBalanceMinor,
    required this.savingsRatePct,
    required this.dailySafeSpendMinor,
    required this.daysRemaining,
    required this.resolvedFixedItems,
    required this.variableTransactions,
  });

  final String month;
  final int variableIncomeMinor;
  final int fixedIncomeMinor;
  final int totalIncomeMinor;
  final int variableExpenseMinor;
  final int fixedExpenseMinor;
  final int totalExpenseMinor;
  final int netBalanceMinor;
  final int savingsRatePct;
  final int dailySafeSpendMinor;
  final int daysRemaining;
  final List<ResolvedRecurringItem> resolvedFixedItems;
  final List<TransactionRecord> variableTransactions;
}

class FinanceEngine {
  const FinanceEngine._();

  static List<ResolvedRecurringItem> resolveRecurringForMonth(
    String month,
    List<RecurringFinanceRuleRecord> rules,
    List<RecurringOverrideRecord> overrides,
  ) {
    final activeBySeries = <String, RecurringFinanceRuleRecord>{};
    final candidates = rules
        .where((r) => r.deletedAt == null)
        .where((r) =>
            r.effectiveFromMonth.compareTo(month) <= 0 &&
            (r.endMonth == null || r.endMonth!.compareTo(month) >= 0))
        .toList()
      ..sort((a, b) {
        final cmp = a.effectiveFromMonth.compareTo(b.effectiveFromMonth);
        return cmp != 0 ? cmp : a.updatedAt.compareTo(b.updatedAt);
      });

    for (final rule in candidates) {
      activeBySeries[rule.seriesId] = rule;
    }

    final overrideMap = <String, RecurringOverrideRecord>{};
    for (final ov in overrides) {
      if (ov.deletedAt != null || ov.month != month) continue;
      overrideMap[ov.seriesId] = ov;
    }

    final items = <ResolvedRecurringItem>[];
    for (final rule in activeBySeries.values) {
      final ov = overrideMap[rule.seriesId];
      items.add(ResolvedRecurringItem(
        seriesId: rule.seriesId,
        ruleId: rule.id,
        type: rule.type,
        title: ov?.title ?? rule.title,
        category: rule.category,
        currency: rule.currency,
        dayOfMonth: rule.dayOfMonth,
        amountMinor: ov?.amountMinor ?? rule.amountMinor,
        baseAmountMinor: rule.amountMinor,
        effectiveFromMonth: rule.effectiveFromMonth,
        endMonth: rule.endMonth,
        skipped: ov?.skipped ?? false,
        paid: ov?.paid ?? false,
        isOverridden: ov != null && (ov.amountMinor != null || ov.title != null),
      ));
    }

    items.sort((a, b) {
      final d = a.dayOfMonth.compareTo(b.dayOfMonth);
      return d != 0 ? d : a.title.compareTo(b.title);
    });
    return items;
  }

  static MonthFinanceSummary computeMonthSummary(
    String month,
    List<TransactionRecord> transactions,
    List<RecurringFinanceRuleRecord> rules,
    List<RecurringOverrideRecord> overrides,
  ) {
    final variable = transactions
        .where((t) => t.deletedAt == null && t.date.startsWith(month))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final fixed = resolveRecurringForMonth(month, rules, overrides);
    final activeFixed = fixed.where((f) => !f.skipped);

    final variableIncome = variable.where((t) => t.type == 'income').fold<int>(0, (s, t) => s + t.amountMinor);
    final variableExpense = variable.where((t) => t.type == 'expense').fold<int>(0, (s, t) => s + t.amountMinor);
    final fixedIncome = activeFixed.where((f) => f.type == 'income').fold<int>(0, (s, f) => s + f.amountMinor);
    final fixedExpense = activeFixed.where((f) => f.type == 'expense').fold<int>(0, (s, f) => s + f.amountMinor);

    final totalIncome = variableIncome + fixedIncome;
    final totalExpense = variableExpense + fixedExpense;
    final net = totalIncome - totalExpense;
    final savingsPct = totalIncome > 0 ? Money.percentMinor(net, totalIncome) : 0;
    final daysRemaining = DateUtil.daysRemainingInMonth(month);
    final dailySafe = (daysRemaining > 0 && net > 0) ? net ~/ daysRemaining : 0;

    return MonthFinanceSummary(
      month: month,
      variableIncomeMinor: variableIncome,
      fixedIncomeMinor: fixedIncome,
      totalIncomeMinor: totalIncome,
      variableExpenseMinor: variableExpense,
      fixedExpenseMinor: fixedExpense,
      totalExpenseMinor: totalExpense,
      netBalanceMinor: net,
      savingsRatePct: savingsPct,
      dailySafeSpendMinor: dailySafe,
      daysRemaining: daysRemaining,
      resolvedFixedItems: fixed,
      variableTransactions: variable,
    );
  }
}
