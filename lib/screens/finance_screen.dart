import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../widgets/common.dart';
import '../widgets/curved_tab_header.dart';
import '../widgets/search_and_review.dart';

/// Read-only Finance dashboard powered strictly by `my_finance_summary.json`
/// synced from My Finance via `Do7aHubSync/` (0 KB offline).
class FinanceScreen extends StatelessWidget {
  const FinanceScreen({
    super.key,
    required this.store,
    required this.onOpenMenu,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fin = store.myFinanceSummary;

    String fmt(int minor, String cur) =>
        Money.formatMinor(minor, currency: cur, privacyHidden: store.privacyMode);

    Future<void> syncNow() async {
      final res = await store.syncFromSafFolder();
      if (!context.mounted) return;
      final msg = !store.safFolderLinked
          ? store.tr('اختر مجلد Do7aHubSync من الإعدادات أولاً', 'Pick Do7aHubSync folder in Settings first')
          : store.tr(
              'تم الفحص • محدث: ${res.updated} • بدون تغيير: ${res.unchanged}',
              'Synced • updated: ${res.updated} • unchanged: ${res.unchanged}',
            );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }

    return Scaffold(
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('المالية', 'Finance'),
            subtitle: store.tr('ملخصك المالي الشهري', 'Monthly financial overview'),
            onOpenMenu: onOpenMenu,
            actions: [
              IconButton(
                tooltip: store.tr('فتح My Finance', 'Open My Finance'),
                onPressed: () async {
                  final ok = await store.launchSiblingApp('my_finance');
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(store.tr('اضبط اسم حزمة My Finance من الإعدادات', 'Configure My Finance package in Settings'))),
                    );
                  }
                },
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.open_in_new_rounded),
              ),
              IconButton(
                tooltip: store.tr('مزامنة الآن', 'Sync Now'),
                onPressed: syncNow,
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.sync_rounded),
              ),
              IconButton(
                tooltip: store.tr('وضع الخصوصية', 'Privacy Mode'),
                onPressed: store.togglePrivacy,
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: Icon(store.privacyMode ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
              children: [
          if (fin == null) ...[
            EmptyStateCard(
              icon: Icons.account_balance_wallet_rounded,
              title: store.tr('بانتظار بيانات My Finance', 'Waiting for My Finance'),
              subtitle: store.tr(
                'هذا التاب للعرض فقط ويقرأ تلقائياً ملف my_finance_summary.json من مجلد Do7aHubSync.',
                'This tab is read-only and reads my_finance_summary.json automatically from Do7aHubSync.',
              ),
              actionLabel: store.safFolderLinked
                  ? store.tr('مزامنة الآن', 'Sync Now')
                  : store.tr('إعداد مجلد المزامنة', 'Link Sync Folder'),
              onAction: store.safFolderLinked ? syncNow : onOpenSettings,
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: store.loadSampleExternalSummaries,
                icon: const Icon(Icons.visibility_rounded, size: 16),
                label: Text(store.tr('معاينة ببيانات تجريبية', 'Preview with sample data')),
              ),
            ),
          ] else ...[
            // Curvy Hero Balance Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    p.tealAccent.withValues(alpha: 0.22),
                    p.cardBg,
                    p.primaryAccent.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: p.tealAccent.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.tealAccent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_outline_rounded, size: 13, color: p.tealAccent),
                            const SizedBox(width: 4),
                            Text(
                              'My Finance • ${fin.month}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.tealAccent),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        fin.updatedAt.length >= 16
                            ? fin.updatedAt.substring(11, 16)
                            : '',
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    store.tr('صافي الرصيد الشهري', 'Monthly Net Balance'),
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    fmt(fin.netBalanceMinor, fin.currency),
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: fin.netBalanceMinor >= 0 ? p.tealAccent : p.danger,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (fin.savingsRatePct / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: p.divider,
                      valueColor: AlwaysStoppedAnimation(p.tealAccent),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    store.tr('نسبة الادخار: ${fin.savingsRatePct}%', 'Savings Rate: ${fin.savingsRatePct}%'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: store.tr('إجمالي الدخل', 'Total Income'),
                    value: fmt(fin.incomeMinor, fin.currency),
                    icon: Icons.arrow_downward_rounded,
                    accent: p.tealAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: store.tr('إجمالي المصروف', 'Total Expenses'),
                    value: fmt(fin.expenseMinor, fin.currency),
                    icon: Icons.arrow_upward_rounded,
                    accent: p.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: store.tr('نسبة الادخار', 'Savings Rate'),
                    value: '${fin.savingsRatePct}%',
                    icon: Icons.savings_rounded,
                    accent: p.primaryAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: store.tr('الفواتير القادمة', 'Upcoming Bills'),
                    value: '${fin.upcomingBillsCount}',
                    icon: Icons.receipt_long_rounded,
                    accent: p.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SnapshotTrendCard(
              title: store.tr('تطور صافي الرصيد', 'Net Balance Trend'),
              snapshots: store.snapshots,
              valueSelector: (s) => s.financeNetMinor != null ? s.financeNetMinor! ~/ 100 : null,
              color: p.tealAccent,
              unit: ' ${fin.currency}',
            ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: p.divider),
              ),
              child: ListTile(
                leading: Icon(Icons.verified_outlined, color: p.tealAccent),
                title: Text(
                  store.tr('مصدر البيانات: my_finance_summary.json', 'Source: my_finance_summary.json'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textPrimary),
                ),
                subtitle: Text(
                  'Hash: ${fin.hash.substring(0, 12)} • ${fin.updatedAt.length >= 16 ? fin.updatedAt.substring(0, 16).replaceAll('T', ' ') : fin.updatedAt}',
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
              ),
            ),
          ],
        ],
      ),
          ),
        ],
      ),
    );
  }
}
