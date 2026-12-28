import 'package:material_ui/material_ui.dart';
import '../../core/data/hub_store.dart';
import '../../core/models/goals_models.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/goals_progress_engine.dart';
import '../../core/utils/money.dart';
import '../../widgets/common.dart';
import 'goals_dialogs.dart';

/// Goals tab supporting both Hierarchical View and List View over the same records.
class GoalsViewsTab extends StatefulWidget {
  const GoalsViewsTab({super.key, required this.store});
  final HubStore store;

  @override
  State<GoalsViewsTab> createState() => _GoalsViewsTabState();
}

class _GoalsViewsTabState extends State<GoalsViewsTab> {
  bool _isHierarchy = true;
  String _query = '';
  String _groupBy = 'area'; // area | status | priority
  String? _areaFilter;
  bool _showArchived = false;
  final Set<String> _collapsedIds = {};

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final today = DateUtil.todayISO();
    final q = _query.trim().toLowerCase();

    final visibleGoals = store.goals.where((g) {
      if (!_showArchived && g.status == GoalStatus.archived) return false;
      if (_areaFilter != null && g.lifeAreaId != _areaFilter) return false;
      if (q.isNotEmpty &&
          !g.title.toLowerCase().contains(q) &&
          !g.description.toLowerCase().contains(q) &&
          !g.tags.any((t) => t.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
      children: [
        // View Switcher (Hierarchy vs List) + Archive toggle
        Row(
          children: [
            Expanded(
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.account_tree_outlined, size: 16),
                    label: Text(store.tr('هرمي', 'Tree'), style: const TextStyle(fontSize: 12)),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.view_list_rounded, size: 16),
                    label: Text(store.tr('قائمة', 'List'), style: const TextStyle(fontSize: 12)),
                  ),
                ],
                selected: {_isHierarchy},
                onSelectionChanged: (s) => setState(() => _isHierarchy = s.first),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              selected: _showArchived,
              label: Text(store.tr('الأرشيف', 'Archive'), style: const TextStyle(fontSize: 11.5)),
              onSelected: (v) => setState(() => _showArchived = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            hintText: store.tr('بحث في الأهداف أو الوسوم...', 'Search goals or tags...'),
          ),
        ),
        const SizedBox(height: 8),
        // Life Area filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  selected: _areaFilter == null,
                  label: Text(store.tr('الكل', 'All'), style: const TextStyle(fontSize: 11.5)),
                  onSelected: (_) => setState(() => _areaFilter = null),
                ),
              ),
              ...store.activeLifeAreas.map((a) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      selected: _areaFilter == a.id,
                      avatar: Icon(a.icon, size: 14, color: a.color),
                      label: Text(a.displayName(store.isAr), style: const TextStyle(fontSize: 11.5)),
                      onSelected: (_) => setState(() => _areaFilter = _areaFilter == a.id ? null : a.id),
                    ),
                  )),
            ],
          ),
        ),
        if (!_isHierarchy) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final entry in [
                ('area', store.tr('حسب المجال', 'By Area')),
                ('status', store.tr('حسب الحالة', 'By Status')),
                ('priority', store.tr('حسب الأولوية', 'By Priority')),
              ])
                ChoiceChip(
                  selected: _groupBy == entry.$1,
                  label: Text(entry.$2, style: const TextStyle(fontSize: 11)),
                  onSelected: (_) => setState(() => _groupBy = entry.$1),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),

        if (visibleGoals.isEmpty)
          EmptyStateCard(
            icon: Icons.flag_outlined,
            title: store.tr('لا توجد أهداف مطابقة', 'No matching goals'),
            subtitle: store.tr('أضف هدفاً جديداً أو اختر من القوالب الجاهزة.', 'Create a new goal or pick a template.'),
            actionLabel: store.tr('إضافة هدف', 'Add Goal'),
            onAction: () => showCreateOrEditGoalSheet(context, store),
          )
        else if (_isHierarchy) ...[
          ..._buildHierarchyNodes(context, store, visibleGoals, null, 0, today),
        ] else ...[
          ..._buildGroupedList(context, store, visibleGoals, today),
        ],

        // Projects Section
        if (store.projects.isNotEmpty) ...[
          const SizedBox(height: 18),
          SectionHeader(
            title: '${store.tr('المشاريع', 'Projects')} (${store.projects.length})',
            trailing: TextButton.icon(
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(store.tr('مشروع', 'Project')),
              onPressed: () => showCreateProjectSheet(context, store),
            ),
          ),
          ...store.projects.map((pr) {
            final pct = GoalsProgressEngine.computeProjectProgress(pr, store.tasks);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: Icon(Icons.folder_special_outlined, color: p.primaryAccent),
                  title: Text(pr.title, style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary)),
                  subtitle: Text('$pct%${pr.endDate.isNotEmpty ? ' • ${pr.endDate}' : ''}', style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
                  children: [
                    ...pr.milestones.map((m) => CheckboxListTile(
                          dense: true,
                          value: m.done,
                          activeColor: p.tealAccent,
                          onChanged: (_) => store.toggleProjectMilestone(pr.id, m.id),
                          title: Text(m.title),
                        )),
                    OverflowBar(
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.add_rounded, size: 15),
                          label: Text(store.tr('معلم', 'Milestone')),
                          onPressed: () async {
                            final ctrl = TextEditingController();
                            await showDialog<void>(
                              context: context,
                              builder: (dctx) => AlertDialog(
                                title: Text(store.tr('معلم جديد', 'New Milestone')),
                                content: TextField(controller: ctrl, autofocus: true),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                                  FilledButton(
                                    onPressed: () {
                                      if (ctrl.text.trim().isNotEmpty) store.addProjectMilestone(pr.id, ctrl.text);
                                      Navigator.pop(dctx);
                                    },
                                    child: Text(store.tr('إضافة', 'Add')),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        TextButton.icon(
                          icon: Icon(Icons.delete_outline_rounded, size: 15, color: p.danger),
                          label: Text(store.tr('حذف', 'Delete'), style: TextStyle(color: p.danger)),
                          onPressed: () => store.deleteProject(pr.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  List<Widget> _buildHierarchyNodes(
    BuildContext context,
    HubStore store,
    List<GoalRecord> pool,
    String? parentId,
    int depth,
    String today,
  ) {
    final idsInPool = pool.map((g) => g.id).toSet();
    final items = pool.where((g) {
      if (parentId == null) {
        return g.parentGoalId == null || g.parentGoalId!.isEmpty || !idsInPool.contains(g.parentGoalId);
      }
      return g.parentGoalId == parentId;
    }).toList();

    final widgets = <Widget>[];
    for (final g in items) {
      final hasChildren = pool.any((c) => c.parentGoalId == g.id);
      final collapsed = _collapsedIds.contains(g.id);
      widgets.add(Padding(
        padding: EdgeInsetsDirectional.only(start: (depth * 14.0).clamp(0, 42), bottom: 8),
        child: _GoalSummaryCard(
          store: store,
          goal: g,
          today: today,
          showExpandToggle: hasChildren,
          collapsed: collapsed,
          onToggleExpand: () => setState(() {
            if (collapsed) {
              _collapsedIds.remove(g.id);
            } else {
              _collapsedIds.add(g.id);
            }
          }),
        ),
      ));
      if (hasChildren && !collapsed) {
        widgets.addAll(_buildHierarchyNodes(context, store, pool, g.id, depth + 1, today));
      }
    }
    return widgets;
  }

  List<Widget> _buildGroupedList(BuildContext context, HubStore store, List<GoalRecord> list, String today) {
    final p = context.palette;
    final groups = <String, List<GoalRecord>>{};
    for (final g in list) {
      final key = switch (_groupBy) {
        'status' => g.status.label(store.isAr),
        'priority' => g.priority.toUpperCase(),
        _ => store.lifeAreaById(g.lifeAreaId).displayName(store.isAr),
      };
      groups.putIfAbsent(key, () => []).add(g);
    }

    final out = <Widget>[];
    for (final entry in groups.entries) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6),
        child: Text(
          '${entry.key} (${entry.value.length})',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.textSecondary),
        ),
      ));
      for (final g in entry.value) {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _GoalSummaryCard(store: store, goal: g, today: today),
        ));
      }
    }
    return out;
  }
}

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard({
    required this.store,
    required this.goal,
    required this.today,
    this.showExpandToggle = false,
    this.collapsed = false,
    this.onToggleExpand,
  });

  final HubStore store;
  final GoalRecord goal;
  final String today;
  final bool showExpandToggle;
  final bool collapsed;
  final VoidCallback? onToggleExpand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final area = store.lifeAreaById(goal.lifeAreaId);
    final pct = GoalsProgressEngine.computeGoalProgress(goal, allGoals: store.goals, allTasks: store.tasks);
    final overdue = GoalsProgressEngine.isOverdue(goal, today);
    final rem = GoalsProgressEngine.remainingLabel(goal.targetDate, today, store.isAr);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: overdue ? p.danger.withValues(alpha: 0.55) : p.divider),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showGoalDetailSheet(context, store, goal.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (showExpandToggle)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      icon: Icon(collapsed ? Icons.chevron_right_rounded : Icons.expand_more_rounded),
                      onPressed: onToggleExpand,
                    ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: area.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: pct >= 100 ? p.tealAccent : area.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (pct / 100.0).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: p.divider,
                  valueColor: AlwaysStoppedAnimation(pct >= 100 ? p.tealAccent : area.color),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${area.displayName(store.isAr)} • ${goal.type.label(store.isAr)} • ${goal.level.label(store.isAr)}',
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  if (rem.isNotEmpty)
                    Text(
                      rem,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: overdue ? p.danger : p.textMuted,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
