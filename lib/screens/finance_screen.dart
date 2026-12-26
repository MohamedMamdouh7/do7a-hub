import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/finance_engine.dart';
import '../core/utils/money.dart';
import '../widgets/common.dart';
import '../widgets/finance_charts.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  String _month = DateUtil.currentMonthISO();

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _showAddTx() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String type = 'expense';
    String category = 'Groceries';
    bool isRecurring = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.store.tr('إضافة معاملة مالية', 'Add Financial Entry'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'expense', label: Text(widget.store.tr('مصروف', 'Expense'))),
                  ButtonSegment(value: 'income', label: Text(widget.store.tr('دخل', 'Income'))),
                ],
                selected: {type},
                onSelectionChanged: (s) => setModal(() => type = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: widget.store.tr('الوصف', 'Description')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: '${widget.store.tr('المبلغ', 'Amount')} (${widget.store.currency})'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: InputDecoration(labelText: widget.store.tr('الفئة', 'Category')),
                items: ['Groceries', 'Housing', 'Transport', 'Bills', 'Salary', 'Freelance', 'Health', 'General']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setModal(() => category = v ?? 'General'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(widget.store.tr('بند شهري ثابت (يتكرر)', 'Fixed monthly recurring item')),
                value: isRecurring,
                onChanged: (v) => setModal(() => isRecurring = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  if (titleCtrl.text.trim().isEmpty) return;
                  try {
                    final minor = Money.parseMajorToMinor(amountCtrl.text);
                    if (minor <= 0) return;
                    if (isRecurring) {
                      widget.store.addRecurringRule(
                        type: type,
                        title: titleCtrl.text,
                        amountMinor: minor,
                        category: category,
                        effectiveFromMonth: _month,
                      );
                    } else {
                      widget.store.addTransaction(
                        type: type,
                        amountMinor: minor,
                        title: titleCtrl.text,
                        category: category,
                      );
                    }
                    Navigator.pop(ctx);
                  } catch (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(widget.store.tr('صيغة المبلغ غير صحيحة', 'Invalid amount format'))),
                    );
                  }
                },
                child: Text(widget.store.tr('حفظ', 'Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditRecurring(ResolvedRecurringItem item) async {
    final titleCtrl = TextEditingController(text: item.title);
    final amountCtrl = TextEditingController(text: Money.minorToInput(item.amountMinor));
    String scope = 'this_month'; // this_month | forward

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.store.tr('تعديل البند الشهري الثابت', 'Edit Fixed Monthly Item'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: widget.store.tr('الاسم', 'Title')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: '${widget.store.tr('المبلغ الجديد', 'New Amount')} (${item.currency})'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'this_month',
                    label: Text(widget.store.tr('هذا الشهر فقط', 'This month only')),
                  ),
                  ButtonSegment(
                    value: 'forward',
                    label: Text(widget.store.tr('من الآن فصاعداً', 'This month forward')),
                  ),
                ],
                selected: {scope},
                onSelectionChanged: (s) => setModal(() => scope = s.first),
              ),
              const SizedBox(height: 6),
              Text(
                scope == 'this_month'
                    ? widget.store.tr('لن تتأثر الشهور السابقة أو القادمة.', 'Past and future months stay untouched.')
                    : widget.store.tr('تحفظ الشهور السابقة قيمتها التاريخية وتُطبق القيمة الجديدة من هذا الشهر.',
                        'Past months preserve history; new value applies from this month forward.'),
                style: TextStyle(fontSize: 11, color: context.palette.textSecondary),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  try {
                    final minor = Money.parseMajorToMinor(amountCtrl.text);
                    if (minor <= 0 || titleCtrl.text.trim().isEmpty) return;
                    if (scope == 'this_month') {
                      widget.store.editRecurringThisMonth(
                        seriesId: item.seriesId,
                        month: _month,
                        newTitle: titleCtrl.text,
                        newAmountMinor: minor,
                      );
                    } else {
                      widget.store.editRecurringFromMonthForward(
                        ruleId: item.ruleId,
                        fromMonth: _month,
                        newTitle: titleCtrl.text,
                        newAmountMinor: minor,
                      );
                    }
                    Navigator.pop(ctx);
                  } catch (_) {}
                },
                child: Text(widget.store.tr('تطبيق التعديل', 'Apply Edit')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddBill() async {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final instCtrl = TextEditingController(text: '0');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('فاتورة / قسط جديد', 'New Bill / Installment')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: widget.store.tr('الاسم', 'Title'))),
            const SizedBox(height: 8),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: widget.store.tr('المبلغ', 'Amount')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: instCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: widget.store.tr('عدد الأقساط (0 للفاتورة العادية)', 'Installments (0 for bill)')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              try {
                final minor = Money.parseMajorToMinor(amtCtrl.text);
                if (minor > 0 && titleCtrl.text.trim().isNotEmpty) {
                  final inst = int.tryParse(instCtrl.text) ?? 0;
                  widget.store.addBill(
                    title: titleCtrl.text,
                    amountMinor: minor,
                    dueDate: DateUtil.addDaysISO(DateUtil.todayISO(), 7),
                    kind: inst > 0 ? 'installment' : 'bill',
                    installmentsTotal: inst,
                  );
                }
              } catch (_) {}
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddSavingsGoal() async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('هدف ادخار جديد', 'New Savings Goal')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: widget.store.tr('الهدف', 'Goal title'))),
            const SizedBox(height: 8),
            TextField(
              controller: targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: widget.store.tr('المبلغ المستهدف', 'Target amount')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              try {
                final minor = Money.parseMajorToMinor(targetCtrl.text);
                if (minor > 0 && titleCtrl.text.trim().isNotEmpty) {
                  widget.store.addSavingsGoal(title: titleCtrl.text, targetMinor: minor);
                }
              } catch (_) {}
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  List<CategorySlice> _buildSlices(MonthFinanceSummary summary, AppPalette p) {
    final totals = <String, int>{};
    for (final tx in summary.variableTransactions.where((t) => t.type == 'expense')) {
      totals[tx.category] = (totals[tx.category] ?? 0) + tx.amountMinor;
    }
    for (final fx in summary.resolvedFixedItems.where((f) => !f.skipped && f.type == 'expense')) {
      totals[fx.category] = (totals[fx.category] ?? 0) + fx.amountMinor;
    }
    final colors = [p.tealAccent, p.primaryAccent, p.warning, p.danger, const Color(0xFF38BDF8), const Color(0xFFA78BFA)];
    final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (var i = 0; i < sorted.length; i++)
        CategorySlice(label: sorted[i].key, amountMinor: sorted[i].value, color: colors[i % colors.length]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final summary = FinanceEngine.computeMonthSummary(
      _month,
      store.transactions,
      store.recurringRules,
      store.recurringOverrides,
    );
    final slices = _buildSlices(summary, p);

    String fmt(int m) => Money.formatMinor(m, currency: store.currency, privacyHidden: store.privacyMode);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: widget.onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('المالية', 'Finance')),
        actions: [
          IconButton(
            tooltip: store.tr('تصدير CSV', 'Export CSV'),
            onPressed: () async {
              final csv = store.exportFinanceCsv();
              await Clipboard.setData(ClipboardData(text: csv));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(store.tr('تم نسخ ملف CSV للمالية إلى الحافظة', 'Finance CSV copied to clipboard'))),
                );
              }
            },
            icon: const Icon(Icons.download_rounded),
          ),
          IconButton(
            onPressed: store.togglePrivacy,
            icon: Icon(store.privacyMode ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: p.tealAccent,
          labelColor: p.tealAccent,
          unselectedLabelColor: p.textSecondary,
          tabs: [
            Tab(text: store.tr('الحركات', 'Entries')),
            Tab(text: store.tr('الثابتة', 'Fixed')),
            Tab(text: store.tr('الفواتير والادخار', 'Bills & Savings')),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTx,
        icon: const Icon(Icons.add_rounded),
        label: Text(store.tr('إضافة', 'Add')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _month = DateUtil.addMonthsISO(_month, -1)),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          DateUtil.formatMonthLabel(_month, store.isAr),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.textPrimary),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _month = DateUtil.addMonthsISO(_month, 1)),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    Text(
                      fmt(summary.netBalanceMinor),
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: summary.netBalanceMinor >= 0 ? p.tealAccent : p.danger,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      store.tr('صافي الرصيد (${summary.savingsRatePct}% ادخار)', 'Net Balance (${summary.savingsRatePct}% savings)'),
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(store.tr('الدخل', 'Income'), style: TextStyle(fontSize: 11, color: p.textMuted)),
                              Text(fmt(summary.totalIncomeMinor),
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: p.tealAccent)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(store.tr('المصروف', 'Expenses'), style: TextStyle(fontSize: 11, color: p.textMuted)),
                              Text(fmt(summary.totalExpenseMinor),
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: p.danger)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(store.tr('آمن يومياً', 'Safe/Day'), style: TextStyle(fontSize: 11, color: p.textMuted)),
                              Text(fmt(summary.dailySafeSpendMinor),
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: p.warning)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                // Entries + Donut Chart
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: [
                    ExpenseDonutChart(
                      slices: slices,
                      currency: store.currency,
                      privacyHidden: store.privacyMode,
                      isAr: store.isAr,
                    ),
                    const SizedBox(height: 12),
                    if (summary.variableTransactions.isEmpty)
                      EmptyStateCard(
                        icon: Icons.receipt_long_rounded,
                        title: store.tr('لا توجد حركات هذا الشهر', 'No entries this month'),
                        subtitle: store.tr('سجل دخلك ومصروفاتك بدقة القروش.', 'Track income and expenses in exact piastres.'),
                      )
                    else
                      ...summary.variableTransactions.map((tx) {
                        final isIncome = tx.type == 'income';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isIncome ? p.tealAccent : p.danger).withValues(alpha: 0.14),
                                child: Icon(
                                  isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                  color: isIncome ? p.tealAccent : p.danger,
                                  size: 18,
                                ),
                              ),
                              title: Text(tx.title, style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                              subtitle: Text('${tx.category} • ${tx.date}', style: TextStyle(fontSize: 11, color: p.textSecondary)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${isIncome ? '+' : '-'}${fmt(tx.amountMinor)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isIncome ? p.tealAccent : p.danger,
                                      fontSize: 12,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.textMuted),
                                    onPressed: () => store.deleteTransaction(tx.id),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
                // Fixed recurring monthly rules with edit scope dialog
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: summary.resolvedFixedItems.isEmpty
                      ? [
                          EmptyStateCard(
                            icon: Icons.repeat_rounded,
                            title: store.tr('لا توجد بنود ثابتة', 'No fixed monthly rules'),
                            subtitle: store.tr('أضف الراتب أو الإيجار مع تفعيل خيار البند الشهري الثابت.',
                                'Add salary or rent with the fixed monthly toggle enabled.'),
                          ),
                        ]
                      : summary.resolvedFixedItems.map((item) {
                          final isIncome = item.type == 'income';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: item.paid,
                                  activeColor: p.tealAccent,
                                  onChanged: (_) => store.toggleRecurringPaid(item.seriesId, _month),
                                ),
                                title: Text(item.title, style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                                subtitle: Text(
                                  '${item.category} • ${store.tr('يوم', 'Day')} ${item.dayOfMonth}${item.isOverridden ? ' • ${store.tr('معدل لهذا الشهر', 'override')}' : ''}',
                                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      fmt(item.amountMinor),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: isIncome ? p.tealAccent : p.textPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.edit_outlined, size: 18, color: p.textSecondary),
                                      onPressed: () => _showEditRecurring(item),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                ),
                // Bills & Savings with Add buttons
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: [
                    SectionHeader(
                      title: store.tr('الفواتير والأقساط', 'Bills & Installments'),
                      trailing: IconButton(icon: const Icon(Icons.add_circle_outline_rounded), onPressed: _showAddBill),
                    ),
                    if (store.bills.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(store.tr('لا توجد فواتير مسجلة.', 'No bills recorded.'), style: TextStyle(color: p.textSecondary)),
                        ),
                      )
                    else
                      ...store.bills.map((b) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: b.paid,
                                  activeColor: p.tealAccent,
                                  onChanged: (_) => store.toggleBillPaid(b.id),
                                ),
                                title: Text(b.title, style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                                subtitle: Text(
                                  '${b.dueDate}${b.installmentsTotal > 0 ? ' • ${b.installmentsPaid}/${b.installmentsTotal}' : ''}',
                                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                                ),
                                trailing: Text(fmt(b.amountMinor), style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary)),
                              ),
                            ),
                          )),
                    const SizedBox(height: 14),
                    SectionHeader(
                      title: store.tr('أهداف الادخار', 'Savings Goals'),
                      trailing: IconButton(icon: const Icon(Icons.add_circle_outline_rounded), onPressed: _showAddSavingsGoal),
                    ),
                    ...store.savingsGoals.map((g) {
                      final ratio = g.targetMinor > 0 ? (g.savedMinor / g.targetMinor).clamp(0.0, 1.0) : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(g.title, style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary)),
                                    ),
                                    Text('${(ratio * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w800, color: p.tealAccent)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 7,
                                    backgroundColor: p.divider,
                                    valueColor: AlwaysStoppedAnimation(p.tealAccent),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${fmt(g.savedMinor)} / ${fmt(g.targetMinor)}',
                                        style: TextStyle(fontSize: 11, color: p.textSecondary)),
                                    TextButton(
                                      onPressed: () => store.addSavingsContribution(g.id, 50000),
                                      child: Text('+500 ${store.currency}'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
