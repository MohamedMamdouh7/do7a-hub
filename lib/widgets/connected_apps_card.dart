import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import 'common.dart';

/// Compact 2x2 grid for all 4 Connected Apps (My Finance, Habits360, CardMemo, Do7a Knowledge).
/// Tapping a linked tile launches the sibling app directly; unlinked opens Settings.
class ConnectedAppsSection extends StatelessWidget {
  const ConnectedAppsSection({
    super.key,
    required this.store,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenSettings;

  Future<void> _openOrSettings(BuildContext context, String appKey, bool linked) async {
    if (!linked) {
      onOpenSettings();
      return;
    }
    final ok = await store.launchSiblingApp(appKey);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(store.tr('التطبيق غير مثبّت أو لم يُعثر عليه', 'App not installed or not found')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fin = store.myFinanceSummary;
    final hab = store.habits360Summary;
    final cm = store.cardMemoSummary;
    final kn = store.do7aKnowledgeSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: store.tr('التطبيقات المرتبطة', 'Connected Apps'),
          trailing: TextButton.icon(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.sync_rounded, size: 15),
            label: Text(store.tr('إدارة', 'Manage'), style: const TextStyle(fontSize: 12)),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _CompactAppTile(
                icon: Icons.account_balance_wallet_rounded,
                accent: p.tealAccent,
                name: 'My Finance',
                linked: fin != null,
                statusText: fin != null ? fin.month : store.tr('غير مرتبط', 'Pending'),
                onTap: () => _openOrSettings(context, 'my_finance', fin != null),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CompactAppTile(
                icon: Icons.track_changes_rounded,
                accent: p.primaryAccent,
                name: 'Habits360',
                linked: hab != null,
                statusText: hab != null ? '${hab.completionPct}% • 🔥${hab.bestStreak}d' : store.tr('غير مرتبط', 'Pending'),
                onTap: () => _openOrSettings(context, 'habits360', hab != null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _CompactAppTile(
                icon: Icons.style_rounded,
                accent: p.warning,
                name: 'CardMemo',
                linked: cm != null,
                statusText: cm != null ? '${cm.wordsToday} ${store.tr('كلمة', 'words')}' : store.tr('غير مرتبط', 'Pending'),
                onTap: () => _openOrSettings(context, 'cardmemo', cm != null),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CompactAppTile(
                icon: Icons.menu_book_rounded,
                accent: const Color(0xFF38BDF8),
                name: 'Do7a Knowledge',
                linked: kn != null,
                statusText: kn != null ? '${kn.totalNotes} ${store.tr('ملاحظة', 'notes')}' : store.tr('غير مرتبط', 'Pending'),
                onTap: () => _openOrSettings(context, 'do7a_knowledge', kn != null),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompactAppTile extends StatelessWidget {
  const _CompactAppTile({
    required this.icon,
    required this.accent,
    required this.name,
    required this.linked,
    required this.statusText,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String name;
  final bool linked;
  final String statusText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (linked ? accent : p.textMuted).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: linked ? accent : p.textMuted),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: linked ? accent : p.textMuted,
                      ),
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
