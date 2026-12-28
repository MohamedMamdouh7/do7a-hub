import 'package:material_ui/material_ui.dart';
import '../../core/data/hub_store.dart';
import '../../core/models/goals_models.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/goals_progress_engine.dart';
import '../../core/utils/money.dart';

/// Create or edit a rich v2 Goal supporting all 7 measurement methods.
Future<void> showCreateOrEditGoalSheet(
  BuildContext context,
  HubStore store, {
  GoalRecord? existing,
  String? defaultParentId,
  String? defaultAreaId,
}) async {
  final p = context.palette;
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final targetDateCtrl = TextEditingController(text: existing?.targetDate ?? '');
  final targetValCtrl = TextEditingController(
    text: existing != null
        ? existing.metric.targetValue.toStringAsFixed(existing.metric.targetValue % 1 == 0 ? 0 : 1)
        : '100',
  );
  final currentValCtrl = TextEditingController(
    text: existing != null
        ? existing.metric.currentValue.toStringAsFixed(existing.metric.currentValue % 1 == 0 ? 0 : 1)
        : '0',
  );
  final unitCtrl = TextEditingController(text: existing?.metric.unit ?? '%');
  final tagsCtrl = TextEditingController(text: existing?.tags.join(', ') ?? '');
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');

  var areaId = existing?.lifeAreaId.isNotEmpty == true
      ? existing!.lifeAreaId
      : (defaultAreaId ?? (store.activeLifeAreas.isNotEmpty ? store.activeLifeAreas.first.id : 'area_personal'));
  var parentId = existing?.parentGoalId ?? defaultParentId;
  var level = existing?.level ?? GoalHierarchyLevel.goal;
  var type = existing?.type ?? GoalType.percentage;
  var status = existing?.status ?? GoalStatus.active;
  var priority = existing?.priority ?? 'medium';
  var linkedModule = existing?.linkedModule;

  final candidateParents = store.goals
      .where((g) => g.id != existing?.id && g.status != GoalStatus.archived && g.status != GoalStatus.cancelled)
      .toList();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) => Padding(
        padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? store.tr('هدف جديد', 'New Goal') : store.tr('تعديل الهدف', 'Edit Goal'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                autofocus: existing == null,
                decoration: InputDecoration(labelText: store.tr('عنوان الهدف', 'Goal Title')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: store.tr('الوصف (اختياري)', 'Description (optional)')),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: store.activeLifeAreas.any((a) => a.id == areaId)
                          ? areaId
                          : store.activeLifeAreas.first.id,
                      decoration: InputDecoration(labelText: store.tr('مجال الحياة', 'Life Area')),
                      items: store.activeLifeAreas
                          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.displayName(store.isAr), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (v) => setModal(() => areaId = v ?? areaId),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<GoalHierarchyLevel>(
                      initialValue: level,
                      decoration: InputDecoration(labelText: store.tr('المستوى', 'Level')),
                      items: GoalHierarchyLevel.values
                          .map((l) => DropdownMenuItem(value: l, child: Text(l.label(store.isAr), style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (v) => setModal(() => level = v ?? level),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<GoalType>(
                      initialValue: type,
                      decoration: InputDecoration(labelText: store.tr('طريقة القياس', 'Tracking Type')),
                      items: GoalType.values
                          .map((t) => DropdownMenuItem(value: t, child: Text(t.label(store.isAr), style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (v) => setModal(() => type = v ?? type),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<GoalStatus>(
                      initialValue: status,
                      decoration: InputDecoration(labelText: store.tr('الحالة', 'Status')),
                      items: GoalStatus.values
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.label(store.isAr), style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (v) => setModal(() => status = v ?? status),
                    ),
                  ),
                ],
              ),
              if (type == GoalType.numeric || type == GoalType.duration || type == GoalType.frequency) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: currentValCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: store.tr('الحالي', 'Current')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: targetValCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: store.tr('المستهدف', 'Target')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: InputDecoration(labelText: store.tr('الوحدة', 'Unit')),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: InputDecoration(labelText: store.tr('الأولوية', 'Priority')),
                      items: ['low', 'medium', 'high', 'urgent']
                          .map((pr) => DropdownMenuItem(value: pr, child: Text(pr.toUpperCase(), style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) => setModal(() => priority = v ?? 'medium'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: targetDateCtrl,
                      decoration: InputDecoration(
                        labelText: store.tr('الموعد النهائي', 'Target Date'),
                        hintText: 'YYYY-MM-DD',
                      ),
                    ),
                  ),
                ],
              ),
              if (candidateParents.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: candidateParents.any((c) => c.id == parentId) ? parentId : null,
                  decoration: InputDecoration(labelText: store.tr('الهدف الأب (اختياري)', 'Parent Goal (optional)')),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(store.tr('بدون أب (مستقل)', 'None (standalone)'))),
                    ...candidateParents.map((g) => DropdownMenuItem<String?>(
                          value: g.id,
                          child: Text(g.title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                        )),
                  ],
                  onChanged: (v) => setModal(() => parentId = v),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: linkedModule,
                decoration: InputDecoration(labelText: store.tr('ربط اختياري مع تطبيق', 'Optional Module Link')),
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(store.tr('بدون ربط', 'None'))),
                  DropdownMenuItem<String?>(value: 'finance', child: Text(store.tr('My Finance (الادخار)', 'My Finance (Savings)'))),
                  DropdownMenuItem<String?>(value: 'habits', child: Text(store.tr('Habits360 (العادات)', 'Habits360 (Habits)'))),
                  DropdownMenuItem<String?>(value: 'cardmemo', child: Text(store.tr('CardMemo (الإنجليزي)', 'CardMemo (English)'))),
                  DropdownMenuItem<String?>(value: 'knowledge', child: Text(store.tr('Do7a Knowledge', 'Do7a Knowledge'))),
                ],
                onChanged: (v) => setModal(() => linkedModule = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tagsCtrl,
                decoration: InputDecoration(labelText: store.tr('وسوم (بفاصلة)', 'Tags (comma separated)')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: store.tr('ملاحظات', 'Notes')),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final metric = GoalMetricConfig(
                    currentValue: double.tryParse(currentValCtrl.text.trim()) ?? 0,
                    targetValue: double.tryParse(targetValCtrl.text.trim()) ?? 100,
                    unit: unitCtrl.text.trim().isEmpty ? '%' : unitCtrl.text.trim(),
                  );
                  final tags = tagsCtrl.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
                  if (existing == null) {
                    await store.addGoalAdvanced(
                      title: titleCtrl.text,
                      description: descCtrl.text,
                      lifeAreaId: areaId,
                      parentGoalId: parentId,
                      level: level,
                      type: type,
                      status: status,
                      priority: priority,
                      targetDate: targetDateCtrl.text.trim(),
                      notes: notesCtrl.text,
                      tags: tags,
                      metric: metric,
                      linkedModule: linkedModule,
                    );
                  } else {
                    final ok = await store.updateGoalAdvanced(
                      id: existing.id,
                      title: titleCtrl.text,
                      description: descCtrl.text,
                      lifeAreaId: areaId,
                      parentGoalId: parentId,
                      clearParentGoalId: parentId == null,
                      level: level,
                      type: type,
                      status: status,
                      priority: priority,
                      targetDate: targetDateCtrl.text.trim(),
                      notes: notesCtrl.text,
                      tags: tags,
                      metric: metric,
                      linkedModule: linkedModule,
                      clearLinkedModule: linkedModule == null,
                    );
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(store.tr('لا يمكن إنشاء علاقة دائرية بين الأهداف', 'Cannot create circular parent link'))),
                      );
                      return;
                    }
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(existing == null ? store.tr('إنشاء الهدف', 'Create Goal') : store.tr('حفظ التعديلات', 'Save Changes')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Detailed Goal Inspector Sheet (progress, numeric updates, weighted milestones, linked tasks, dependencies & history).
Future<void> showGoalDetailSheet(BuildContext context, HubStore store, String goalId) async {
  final p = context.palette;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final goal = store.goals.where((g) => g.id == goalId).firstOrNull;
        if (goal == null) return const SizedBox.shrink();
        final area = store.lifeAreaById(goal.lifeAreaId);
        final today = DateUtil.todayISO();
        final goalPct = GoalsProgressEngine.computeGoalProgress(goal, allGoals: store.goals, allTasks: store.tasks);
        final linkedTasks = store.tasks.where((t) => t.goalId == goal.id).toList();
        final taskPct = GoalsProgressEngine.checklistTasksPct(linkedTasks);
        final overdue = GoalsProgressEngine.isOverdue(goal, today);
        final deps = store.goalRelations.where((r) => r.sourceId == goal.id).toList();
        final history = store.goalHistory.where((h) => h.goalId == goal.id).take(8).toList();

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          expand: false,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: p.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: area.color.withValues(alpha: 0.18),
                    child: Icon(area.icon, color: area.color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(goal.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.textPrimary)),
                        Text(
                          '${area.displayName(store.isAr)} • ${goal.type.label(store.isAr)} • ${goal.status.label(store.isAr)}',
                          style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showCreateOrEditGoalSheet(context, store, existing: goal);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Separate Goal Progress vs Task Progress
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.tealAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text('$goalPct%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.tealAccent)),
                          Text(store.tr('تقدم الهدف', 'Goal Progress'), style: TextStyle(fontSize: 11, color: p.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.primaryAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            linkedTasks.isEmpty ? '—' : '$taskPct%',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.primaryAccent),
                          ),
                          Text(store.tr('تقدم المهام (${linkedTasks.length})', 'Tasks (${linkedTasks.length})'), style: TextStyle(fontSize: 11, color: p.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (goal.targetDate.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${goal.targetDate} • ${GoalsProgressEngine.remainingLabel(goal.targetDate, today, store.isAr)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: overdue ? p.danger : p.textSecondary,
                  ),
                ),
              ],
              // Optional Live Module Integration summary (read-only!)
              if (goal.linkedModule != null) ...[
                const SizedBox(height: 10),
                _LinkedModuleBanner(store: store, module: goal.linkedModule!),
              ],
              // Quick value updater for Numeric/Duration/Frequency goals
              if (goal.type == GoalType.numeric || goal.type == GoalType.duration || goal.type == GoalType.frequency) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: Text(
                      '${goal.metric.currentValue.toStringAsFixed(goal.metric.currentValue % 1 == 0 ? 0 : 1)} / ${goal.metric.targetValue.toStringAsFixed(goal.metric.targetValue % 1 == 0 ? 0 : 1)} ${goal.metric.unit}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final ctrl = TextEditingController(text: goal.metric.currentValue.toString());
                        await showDialog<void>(
                          context: ctx,
                          builder: (dctx) => AlertDialog(
                            title: Text(store.tr('تحديث القيمة', 'Update Value')),
                            content: TextField(
                              controller: ctrl,
                              autofocus: true,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(suffixText: goal.metric.unit),
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                              FilledButton(
                                onPressed: () {
                                  final v = double.tryParse(ctrl.text.trim());
                                  if (v != null) store.setGoalCurrentValue(goal.id, v);
                                  Navigator.pop(dctx);
                                },
                                child: Text(store.tr('حفظ', 'Save')),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Text(store.tr('تحديث', 'Update')),
                    ),
                  ),
                ),
              ],
              // Boolean toggle
              if (goal.type == GoalType.boolean) ...[
                const SizedBox(height: 10),
                SwitchListTile(
                  title: Text(store.tr('تم إنجاز الهدف', 'Goal Completed')),
                  value: goalPct >= 100,
                  onChanged: (v) => store.updateGoalAdvanced(
                    id: goal.id,
                    manualProgress: v ? 100 : 0,
                    status: v ? GoalStatus.completed : GoalStatus.active,
                  ),
                ),
              ],
              // Weighted Milestones
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(store.tr('المعالم الموزونة', 'Weighted Milestones'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary)),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(store.tr('معلم', 'Milestone')),
                    onPressed: () async {
                      final tCtrl = TextEditingController();
                      final wCtrl = TextEditingController(text: '1');
                      await showDialog<void>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: Text(store.tr('إضافة معلم', 'Add Milestone')),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(controller: tCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('العنوان', 'Title'))),
                              const SizedBox(height: 8),
                              TextField(
                                controller: wCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(labelText: store.tr('الوزن (أهميته)', 'Weight')),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                            FilledButton(
                              onPressed: () {
                                if (tCtrl.text.trim().isNotEmpty) {
                                  store.addWeightedMilestone(
                                    goal.id,
                                    title: tCtrl.text,
                                    weight: double.tryParse(wCtrl.text.trim()) ?? 1,
                                  );
                                }
                                Navigator.pop(dctx);
                              },
                              child: Text(store.tr('إضافة', 'Add')),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              ...goal.weightedMilestones.map((m) => CheckboxListTile(
                    dense: true,
                    value: m.done,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleWeightedMilestone(goal.id, m.id),
                    title: Text(m.title, style: TextStyle(decoration: m.done ? TextDecoration.lineThrough : null)),
                    subtitle: Text('${store.tr('الوزن', 'Weight')}: ${m.weight}', style: TextStyle(fontSize: 11, color: p.textMuted)),
                  )),
              // Linked Tasks
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(store.tr('المهام المرتبطة', 'Linked Tasks'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary)),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(store.tr('مهمة', 'Task')),
                    onPressed: () async {
                      final ctrl = TextEditingController();
                      await showDialog<void>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: Text(store.tr('مهمة جديدة للهدف', 'New Task for Goal')),
                          content: TextField(controller: ctrl, autofocus: true),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                            FilledButton(
                              onPressed: () {
                                if (ctrl.text.trim().isNotEmpty) {
                                  store.addGoalTask(goalId: goal.id, title: ctrl.text);
                                }
                                Navigator.pop(dctx);
                              },
                              child: Text(store.tr('إضافة', 'Add')),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              ...linkedTasks.map((t) => CheckboxListTile(
                    dense: true,
                    value: t.completed,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleTask(t.id),
                    title: Text(t.title, style: TextStyle(decoration: t.completed ? TextDecoration.lineThrough : null)),
                  )),
              // Dependencies
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(store.tr('الاعتماديات', 'Dependencies'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary)),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.link_rounded, size: 16),
                    label: Text(store.tr('ربط', 'Link')),
                    onPressed: () async {
                      final others = store.goals.where((o) => o.id != goal.id).toList();
                      if (others.isEmpty) return;
                      String chosen = others.first.id;
                      await showDialog<void>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: Text(store.tr('يعتمد على هدف:', 'Depends on Goal:')),
                          content: DropdownButtonFormField<String>(
                            initialValue: chosen,
                            items: others.map((o) => DropdownMenuItem(value: o.id, child: Text(o.title, overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) => chosen = v ?? chosen,
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                            FilledButton(
                              onPressed: () async {
                                final ok = await store.addGoalDependency(sourceGoalId: goal.id, dependsOnGoalId: chosen);
                                if (dctx.mounted) Navigator.pop(dctx);
                                if (!ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(store.tr('لا يمكن إنشاء اعتماد دائري', 'Circular dependency blocked'))),
                                  );
                                }
                              },
                              child: Text(store.tr('حفظ', 'Save')),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              ...deps.map((r) {
                final target = store.goals.where((o) => o.id == r.targetId).firstOrNull;
                return ListTile(
                  dense: true,
                  leading: Icon(Icons.subdirectory_arrow_right_rounded, size: 18, color: p.warning),
                  title: Text(target?.title ?? r.targetId),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    onPressed: () => store.removeGoalDependency(r.id),
                  ),
                );
              }),
              // History
              if (history.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(store.tr('سجل التغييرات', 'History'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary)),
                const SizedBox(height: 6),
                ...history.map((h) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${h.timestamp.length >= 10 ? h.timestamp.substring(0, 10) : h.timestamp}: ${h.summary}',
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                    )),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(goal.status == GoalStatus.archived ? Icons.unarchive_rounded : Icons.archive_outlined, size: 17),
                      label: Text(goal.status == GoalStatus.archived ? store.tr('استعادة', 'Restore') : store.tr('أرشفة', 'Archive')),
                      onPressed: () {
                        if (goal.status == GoalStatus.archived) {
                          store.restoreGoal(goal.id);
                        } else {
                          store.archiveGoal(goal.id);
                        }
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: p.danger),
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: Text(store.tr('حذف', 'Delete')),
                      onPressed: () {
                        store.deleteGoal(goal.id);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _LinkedModuleBanner extends StatelessWidget {
  const _LinkedModuleBanner({required this.store, required this.module});
  final HubStore store;
  final String module;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = switch (module) {
      'finance' => store.myFinanceSummary != null
          ? 'My Finance: ${Money.formatMinor(store.myFinanceSummary!.netBalanceMinor, currency: store.myFinanceSummary!.currency, privacyHidden: store.privacyMode)} (${store.myFinanceSummary!.savingsRatePct}%)'
          : store.tr('My Finance غير مزامن بعد', 'My Finance not synced yet'),
      'habits' => store.habits360Summary != null
          ? 'Habits360: ${store.habits360Summary!.completionPct}% • 🔥${store.habits360Summary!.bestStreak}d'
          : store.tr('Habits360 غير مزامن بعد', 'Habits360 not synced yet'),
      'cardmemo' => store.cardMemoSummary != null
          ? 'CardMemo: ${store.cardMemoSummary!.wordsToday} ${store.tr('كلمة اليوم', 'words today')}'
          : store.tr('CardMemo غير مزامن بعد', 'CardMemo not synced yet'),
      _ => store.do7aKnowledgeSummary != null
          ? 'Do7a Knowledge: ${store.do7aKnowledgeSummary!.totalNotes} ${store.tr('ملاحظة', 'notes')}'
          : store.tr('Do7a Knowledge غير مزامن بعد', 'Do7a Knowledge not synced yet'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.primaryAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.primaryAccent.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_rounded, size: 16, color: p.primaryAccent),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary))),
        ],
      ),
    );
  }
}

Future<void> showCreateProjectSheet(BuildContext context, HubStore store) async {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final endCtrl = TextEditingController();
  String? parentGoalId;
  String areaId = store.activeLifeAreas.isNotEmpty ? store.activeLifeAreas.first.id : 'area_personal';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) => Padding(
        padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(store.tr('مشروع جديد', 'New Project'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(controller: titleCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('اسم المشروع', 'Project Title'))),
            const SizedBox(height: 8),
            TextField(controller: descCtrl, decoration: InputDecoration(labelText: store.tr('الوصف', 'Description'))),
            const SizedBox(height: 8),
            if (store.goals.isNotEmpty)
              DropdownButtonFormField<String?>(
                initialValue: parentGoalId,
                decoration: InputDecoration(labelText: store.tr('مرتبط بهدف', 'Linked Goal')),
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(store.tr('بدون هدف', 'None'))),
                  ...store.goals.map((g) => DropdownMenuItem<String?>(value: g.id, child: Text(g.title, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (v) => setModal(() => parentGoalId = v),
              ),
            const SizedBox(height: 8),
            TextField(controller: endCtrl, decoration: InputDecoration(labelText: store.tr('تاريخ الانتهاء (YYYY-MM-DD)', 'End Date'))),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isNotEmpty) {
                  store.addProject(
                    title: titleCtrl.text,
                    description: descCtrl.text,
                    parentGoalId: parentGoalId,
                    lifeAreaId: areaId,
                    endDate: endCtrl.text.trim(),
                  );
                }
                Navigator.pop(ctx);
              },
              child: Text(store.tr('إنشاء المشروع', 'Create Project')),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Full Project Detail Inspector Sheet (progress, weighted milestones, linked tasks, delete).
Future<void> showProjectDetailSheet(BuildContext context, HubStore store, String projectId) async {
  final p = context.palette;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final project = store.projects.where((pr) => pr.id == projectId).firstOrNull;
        if (project == null) return const SizedBox.shrink();
        final area = store.lifeAreaById(project.lifeAreaId);
        final parentGoal = project.parentGoalId != null
            ? store.goals.where((g) => g.id == project.parentGoalId).firstOrNull
            : null;
        final linkedTasks = store.tasks.where((t) => t.goalId == project.id).toList();
        final projPct = GoalsProgressEngine.computeProjectProgress(project, store.tasks);
        final taskPct = GoalsProgressEngine.checklistTasksPct(linkedTasks);

        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          expand: false,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: p.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: area.color.withValues(alpha: 0.18),
                    child: Icon(Icons.folder_special_outlined, color: area.color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(project.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.textPrimary)),
                        Text(
                          '${area.displayName(store.isAr)}${parentGoal != null ? ' • ${parentGoal.title}' : ''}',
                          style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.danger),
                    onPressed: () {
                      store.deleteProject(project.id);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              if (project.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(project.description, style: TextStyle(fontSize: 13, color: p.textSecondary)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: p.tealAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        children: [
                          Text('$projPct%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.tealAccent)),
                          Text(store.tr('تقدم المشروع', 'Project Progress'), style: TextStyle(fontSize: 11, color: p.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: p.primaryAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        children: [
                          Text(linkedTasks.isEmpty ? '—' : '$taskPct%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.primaryAccent)),
                          Text(store.tr('المهام (${linkedTasks.length})', 'Tasks (${linkedTasks.length})'), style: TextStyle(fontSize: 11, color: p.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Text(store.tr('المعالم الموزونة', 'Weighted Milestones'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary))),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(store.tr('معلم', 'Milestone')),
                    onPressed: () async {
                      final tCtrl = TextEditingController();
                      final wCtrl = TextEditingController(text: '1');
                      await showDialog<void>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: Text(store.tr('إضافة معلم', 'Add Milestone')),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(controller: tCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('العنوان', 'Title'))),
                              const SizedBox(height: 8),
                              TextField(controller: wCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: store.tr('الوزن', 'Weight'))),
                            ],
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                            FilledButton(
                              onPressed: () {
                                if (tCtrl.text.trim().isNotEmpty) {
                                  store.addProjectMilestone(project.id, tCtrl.text, weight: double.tryParse(wCtrl.text.trim()) ?? 1);
                                }
                                Navigator.pop(dctx);
                              },
                              child: Text(store.tr('إضافة', 'Add')),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              ...project.milestones.map((m) => CheckboxListTile(
                    dense: true,
                    value: m.done,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleProjectMilestone(project.id, m.id),
                    title: Text(m.title, style: TextStyle(decoration: m.done ? TextDecoration.lineThrough : null)),
                    subtitle: Text('${store.tr('الوزن', 'Weight')}: ${m.weight}', style: TextStyle(fontSize: 11, color: p.textMuted)),
                  )),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(store.tr('مهام المشروع', 'Project Tasks'), style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary))),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(store.tr('مهمة', 'Task')),
                    onPressed: () async {
                      final ctrl = TextEditingController();
                      await showDialog<void>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: Text(store.tr('مهمة جديدة للمشروع', 'New Project Task')),
                          content: TextField(controller: ctrl, autofocus: true),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                            FilledButton(
                              onPressed: () {
                                if (ctrl.text.trim().isNotEmpty) {
                                  store.addGoalTask(goalId: project.id, title: ctrl.text);
                                }
                                Navigator.pop(dctx);
                              },
                              child: Text(store.tr('إضافة', 'Add')),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              ...linkedTasks.map((t) => CheckboxListTile(
                    dense: true,
                    value: t.completed,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleTask(t.id),
                    title: Text(t.title, style: TextStyle(decoration: t.completed ? TextDecoration.lineThrough : null)),
                  )),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> _showLifeAreaEditorDialog(BuildContext context, HubStore store, {LifeAreaRecord? existing}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final nameArCtrl = TextEditingController(text: existing?.nameAr ?? '');
  var colorHex = existing?.colorHex ?? '#2DD4BF';
  var iconKey = existing?.iconKey ?? 'star';

  const paletteHex = ['#2DD4BF', '#3B82F6', '#10B981', '#F59E0B', '#EF4444', '#EC4899', '#8B5CF6', '#06B6D4'];
  const iconKeys = ['star', 'spirituality', 'career', 'learning', 'health', 'finance', 'family', 'lifestyle', 'growth', 'home'];

  await showDialog<void>(
    context: context,
    builder: (dctx) => StatefulBuilder(
      builder: (dctx, setModal) => AlertDialog(
        title: Text(existing == null ? store.tr('مجال حياة جديد', 'New Life Area') : store.tr('تعديل المجال', 'Edit Life Area')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: nameArCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('الاسم بالعربية', 'Arabic Name'))),
              const SizedBox(height: 8),
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: store.tr('الاسم بالإنجليزية', 'English Name'))),
              const SizedBox(height: 12),
              Text(store.tr('اللون', 'Color'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: paletteHex.map((hex) {
                  final c = Color(int.parse('FF${hex.substring(1)}', radix: 16));
                  final selected = colorHex.toUpperCase() == hex;
                  return InkWell(
                    onTap: () => setModal(() => colorHex = hex),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: selected ? Border.all(color: Colors.white, width: 2.5) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(store.tr('الأيقونة', 'Icon'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: iconKeys.map((k) {
                  final selected = iconKey == k;
                  return ChoiceChip(
                    selected: selected,
                    label: Icon(LifeAreaRecord.iconForKey(k), size: 18),
                    onSelected: (_) => setModal(() => iconKey = k),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final en = nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : nameArCtrl.text.trim();
              final ar = nameArCtrl.text.trim().isNotEmpty ? nameArCtrl.text.trim() : nameCtrl.text.trim();
              if (en.isEmpty && ar.isEmpty) return;
              if (existing == null) {
                store.addLifeArea(name: en, nameAr: ar, colorHex: colorHex, iconKey: iconKey);
              } else {
                store.updateLifeArea(id: existing.id, name: en, nameAr: ar, colorHex: colorHex, iconKey: iconKey);
              }
              Navigator.pop(dctx);
            },
            child: Text(store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    ),
  );
}

Future<void> showLifeAreasManagerSheet(BuildContext context, HubStore store) async {
  final p = context.palette;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final sorted = [...store.lifeAreas]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.74,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(store.tr('مجالات الحياة', 'Life Areas'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary)),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: Text(store.tr('مجال', 'Add')),
                      onPressed: () => _showLifeAreaEditorDialog(ctx, store),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (ctx, i) {
                    final a = sorted[i];
                    return ListTile(
                      onTap: () => _showLifeAreaEditorDialog(ctx, store, existing: a),
                      leading: CircleAvatar(
                        backgroundColor: a.color.withValues(alpha: 0.18),
                        child: Icon(a.icon, color: a.color, size: 19),
                      ),
                      title: Text(a.displayName(store.isAr), style: TextStyle(decoration: a.archived ? TextDecoration.lineThrough : null)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.arrow_upward_rounded, size: 17), onPressed: () => store.reorderLifeArea(a.id, -1)),
                          IconButton(icon: const Icon(Icons.arrow_downward_rounded, size: 17), onPressed: () => store.reorderLifeArea(a.id, 1)),
                          IconButton(
                            icon: Icon(a.archived ? Icons.unarchive_rounded : Icons.archive_outlined, size: 18),
                            onPressed: () => store.updateLifeArea(id: a.id, archived: !a.archived),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showGoalTemplatesSheet(BuildContext context, HubStore store) async {
  final p = context.palette;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(store.tr('قوالب أهداف جاهزة', 'Goal Templates'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary)),
            const SizedBox(height: 10),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: store.goalTemplates
                    .map((tpl) => Card(
                          child: ListTile(
                            leading: Icon(Icons.auto_awesome_rounded, color: p.tealAccent),
                            title: Text(tpl.displayTitle(store.isAr)),
                            subtitle: Text('${tpl.type.label(store.isAr)} • ${tpl.defaultTarget} ${tpl.unit}', style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
                            trailing: FilledButton.tonal(
                              onPressed: () async {
                                await store.applyGoalTemplate(tpl);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: Text(store.tr('استخدام', 'Use')),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
