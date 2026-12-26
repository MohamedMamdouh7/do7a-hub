import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import 'common.dart';

/// Displays the 3 connected sibling apps' read-only cached summaries on HomeScreen.
class ConnectedAppsSection extends StatelessWidget {
  const ConnectedAppsSection({
    super.key,
    required this.store,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenSettings;

  String _shortTime(String? iso) {
    if (iso == null || iso.length < 16) return store.tr('غير مرتبط', 'Not linked');
    return iso.substring(11, 16);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fin = store.myFinanceSummary;
    final hab = store.habits360Summary;
    final cm = store.cardMemoSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: store.tr('ملخص تطبيقاتي المرتبطة', 'Connected Apps Hub'),
          trailing: TextButton.icon(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.sync_rounded, size: 16),
            label: Text(store.tr('إدارة الربط', 'Manage')),
          ),
        ),
        // 1. My Finance summary
        _SummaryCard(
          icon: Icons.account_balance_wallet_rounded,
          accent: p.tealAccent,
          title: 'My Finance',
          badge: fin != null ? _shortTime(fin.updatedAt) : store.tr('غير مرتبط', 'Pending'),
          connected: fin != null,
          body: fin == null
              ? store.tr('بانتظار my_finance_summary.json من مجلد Do7aHubSync أو Drive.',
                  'Waiting for my_finance_summary.json from Do7aHubSync or Drive.')
              : '${store.tr('الصافي', 'Net')}: ${Money.formatMinor(fin.netBalanceMinor, currency: fin.currency, privacyHidden: store.privacyMode)}'
                  '  •  ${store.tr('ادخار', 'Savings')} ${fin.savingsRatePct}%'
                  '  •  ${fin.upcomingBillsCount} ${store.tr('فواتير', 'bills')}',
          onTap: onOpenSettings,
        ),
        const SizedBox(height: 8),
        // 2. Habits360 summary
        _SummaryCard(
          icon: Icons.track_changes_rounded,
          accent: p.primaryAccent,
          title: 'Habits360',
          badge: hab != null ? _shortTime(hab.updatedAt) : store.tr('غير مرتبط', 'Pending'),
          connected: hab != null,
          body: hab == null
              ? store.tr('بانتظار habits360_summary.json من مجلد Do7aHubSync أو Drive.',
                  'Waiting for habits360_summary.json from Do7aHubSync or Drive.')
              : '${hab.doneToday}/${hab.totalHabits} ${store.tr('اليوم', 'today')}'
                  ' (${hab.completionPct}%)'
                  '  •  ❄️ ${hab.skippedToday}'
                  '  •  🔥 ${hab.bestStreak}d',
          onTap: onOpenSettings,
        ),
        const SizedBox(height: 8),
        // 3. CardMemo summary
        _SummaryCard(
          icon: Icons.style_rounded,
          accent: p.warning,
          title: 'CardMemo',
          badge: cm != null ? _shortTime(cm.updatedAt) : store.tr('غير مرتبط', 'Pending'),
          connected: cm != null,
          body: cm == null
              ? store.tr('بانتظار cardmemo_summary.json من مجلد Do7aHubSync أو Drive.',
                  'Waiting for cardmemo_summary.json from Do7aHubSync or Drive.')
              : '${cm.wordsToday} ${store.tr('كلمة', 'words')}'
                  '  •  ${cm.videosToday} ${store.tr('فيديو', 'videos')}'
                  '  •  ${cm.grammarToday} ${store.tr('قاعدة', 'grammar')}'
                  '  •  ${cm.reviewMinutesToday}m',
          onTap: onOpenSettings,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.badge,
    required this.connected,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String badge;
  final bool connected;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: p.textPrimary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: (connected ? p.tealAccent : p.textMuted).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: connected ? p.tealAccent : p.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
