import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import 'common.dart';

/// Compact bottom strip for Connected Apps Hub (My Finance, Habits360, CardMemo).
class ConnectedAppsSection extends StatelessWidget {
  const ConnectedAppsSection({
    super.key,
    required this.store,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenSettings;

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
                onTap: onOpenSettings,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CompactAppTile(
                icon: Icons.track_changes_rounded,
                accent: p.primaryAccent,
                name: 'Habits360',
                linked: hab != null,
                statusText: hab != null ? '${hab.completionPct}%' : store.tr('غير مرتبط', 'Pending'),
                onTap: onOpenSettings,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CompactAppTile(
                icon: Icons.style_rounded,
                accent: p.warning,
                name: 'CardMemo',
                linked: cm != null,
                statusText: cm != null ? '${cm.wordsToday}w' : store.tr('غير مرتبط', 'Pending'),
                onTap: onOpenSettings,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: (linked ? accent : p.textMuted).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: linked ? accent : p.textMuted),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                statusText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: linked ? accent : p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
