import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import 'core.dart';
import 'shared.dart';

// ───────────────────────── plan ─────────────────────────

class PlanPart {
  PlanPart(this.title, {this.due, this.done = false});
  String title;
  DateTime? due;
  bool done;
}

class Plan {
  Plan({
    required this.title,
    required this.category,
    required this.deadline,
    required this.parts,
  });

  static const partPoints = 5; // per finished part
  static const bonusPoints = 20; // extra when the whole plan is finished

  String title;
  String category;
  DateTime deadline;
  List<PlanPart> parts;

  int get doneCount => parts.where((p) => p.done).length;
  int get remaining => parts.length - doneCount;
  bool get isComplete => parts.isNotEmpty && remaining == 0;
  double get progress => parts.isEmpty ? 0 : doneCount / parts.length;
  int get earned => doneCount * partPoints + (isComplete ? bonusPoints : 0);

  int get daysLeft {
    final diff = DateUtils.dateOnly(deadline)
        .difference(DateUtils.dateOnly(DateTime.now()));
    return (diff.inHours / 24).round();
  }
}

void applyPlan(Plan target, Plan r) {
  target.title = r.title;
  target.category = r.category;
  target.deadline = r.deadline;
  target.parts = r.parts;
}

Color planColor(Plan p) {
  if (p.isComplete) return AppColors.greenLight;
  final d = p.daysLeft;
  if (d <= 1) return AppColors.red;
  if (d <= 3) return AppColors.amber;
  return AppColors.muted;
}

String deadlineText(Plan p) {
  if (p.isComplete) return 'Completed';
  final d = p.daysLeft;
  if (d < 0) return 'Overdue by ${plural(-d, 'day')}';
  if (d == 0) return 'Due today';
  if (d == 1) return 'Due tomorrow';
  return 'Due ${fmtDate(p.deadline)} · $d days left';
}

// Tells the user how fast they need to go to finish on time.
String paceText(Plan p) {
  if (p.isComplete) return 'All parts done. Great work!';
  final d = p.daysLeft;
  if (d < 0)
    return '${plural(p.remaining, 'part')} left. Finish them as soon as you can.';
  if (d == 0) return '${plural(p.remaining, 'part')} left. Finish today!';
  final per = p.remaining / d;
  final txt = per == per.roundToDouble()
      ? '${per.round()}'
      : per.toStringAsFixed(1);
  return 'Aim for ~$txt ${per == 1 ? 'part' : 'parts'} per day to finish on time.';
}

// ───────────────────────── plan_controller ─────────────────────────

/// Owns the plans (goals with a deadline) and every change made to them.
class PlanController extends ChangeNotifier {
  // In-memory sample plans (dates are relative to today so the demo always works).
  final List<Plan> plans = [
    Plan(
      title: 'Complete DL course',
      category: 'Study',
      deadline: daysFromToday(3),
      parts: [
        PlanPart('Neural network basics', due: daysFromToday(0), done: true),
        PlanPart('CNNs and image models', due: daysFromToday(1)),
        PlanPart('RNNs and LSTMs', due: daysFromToday(2)),
        PlanPart('Transformers', due: daysFromToday(3)),
      ],
    ),
    Plan(
      title: 'Read research papers',
      category: 'Study',
      deadline: daysFromToday(1),
      parts: [
        PlanPart('Paper 1: ResNet', due: daysFromToday(0), done: true),
        PlanPart('Paper 2: Attention', due: daysFromToday(1)),
        PlanPart('Paper 3: BERT', due: daysFromToday(1)),
      ],
    ),
  ];

  /// Points earned from plan parts (+ completion bonus).
  int get points => plans.fold<int>(0, (sum, p) => sum + p.earned);

  void add(Plan p) {
    plans.add(p);
    notifyListeners();
  }

  void remove(Plan p) {
    plans.remove(p);
    notifyListeners();
  }

  /// Call after a plan or one of its parts was changed in place.
  void refresh() => notifyListeners();
}

// ───────────────────────── plan_flows ─────────────────────────

/// Opens the "New Plan" sheet and adds the result.
Future<void> showNewPlan(BuildContext context, PlanController plans) async {
  final result = await PlanSheet.show(context);
  if (result == null) return;
  plans.add(result);
}

/// Opens the detail screen where the parts of [plan] are ticked off.
void openPlanDetail(BuildContext context, PlanController plans, Plan plan) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlanDetailPage(
        plan: plan,
        onChanged: plans.refresh,
        onDelete: () => plans.remove(plan),
      ),
    ),
  );
}

// ───────────────────────── plans_page ─────────────────────────

class PlansPage extends StatelessWidget {
  const PlansPage({super.key, required this.plans, required this.onOpen});
  final List<Plan> plans;
  final void Function(Plan) onOpen;

  @override
  Widget build(BuildContext context) {
    final sorted = [...plans]
      ..sort((a, b) {
        if (a.isComplete != b.isComplete) return a.isComplete ? 1 : -1;
        return a.deadline.compareTo(b.deadline);
      });
    final active = sorted.where((p) => !p.isComplete).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
      children: [
        const Text(
          'Plans',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const Text(
          'Big goals, split into small parts',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2010),
            border: Border.all(color: const Color(0xFF6B4A18)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.flag_outlined, size: 14, color: AppColors.amber),
                  SizedBox(width: 6),
                  Text(
                    'Active Plans',
                    style: TextStyle(color: AppColors.amber, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${active.length} ',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(
                      text: 'in progress',
                      style: TextStyle(fontSize: 14, color: AppColors.amber),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                active.isEmpty
                    ? 'No upcoming deadlines'
                    : 'Next: ${active.first.title} · ${deadlineText(active.first)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.amber),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (plans.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                'No plans yet. Tap "New Plan" to set a goal.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ),
        for (final p in sorted)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PlanCard(plan: p, onTap: () => onOpen(p)),
          ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.onTap});
  final Plan plan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = plan.isComplete;
    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1A3D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.flag_outlined,
                      size: 20,
                      color: Color(0xFFA5A0FF),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Tag(plan.category),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                deadlineText(plan),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: planColor(plan),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(plan.progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: done ? AppColors.greenLight : AppColors.text,
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: plan.progress,
                  minHeight: 6,
                  backgroundColor: AppColors.border,
                  color: done ? AppColors.greenLight : AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${plan.doneCount} / ${plan.parts.length} parts · ${paceText(plan)}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── plan_detail_page ─────────────────────────

class PlanDetailPage extends StatefulWidget {
  const PlanDetailPage({
    super.key,
    required this.plan,
    required this.onChanged,
    required this.onDelete,
  });
  final Plan plan;
  final VoidCallback onChanged; // refresh the shell (points, list)
  final VoidCallback onDelete;

  @override
  State<PlanDetailPage> createState() => _PlanDetailPageState();
}

class _PlanDetailPageState extends State<PlanDetailPage> {
  Plan get plan => widget.plan;

  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  void _togglePart(PlanPart part) {
    final wasComplete = plan.isComplete;
    part.done = !part.done;
    _changed();
    if (!wasComplete && plan.isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Plan complete! +${Plan.bonusPoints} bonus points'),
        ),
      );
    }
  }

  Future<void> _addPart() async {
    final r = await PartSheet.show(context, deadline: plan.deadline);
    if (r == null) return;
    plan.parts.add(PlanPart(r.title, due: r.due));
    _changed();
  }

  Future<void> _editPart(PlanPart part) async {
    final r = await PartSheet.show(
      context,
      deadline: plan.deadline,
      part: part,
    );
    if (r == null) return;
    part.title = r.title;
    part.due = r.due;
    _changed();
  }

  void _deletePart(PlanPart part) {
    plan.parts.remove(part);
    _changed();
  }

  Future<void> _editPlan() async {
    final r = await PlanSheet.show(context, plan: plan);
    if (r == null) return;
    applyPlan(plan, r);
    _changed();
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete plan?'),
        content: Text(
          '"${plan.title}" and its ${plural(plan.parts.length, 'part')} will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.onDelete();
      Navigator.pop(context);
    }
  }

  Widget _partRow(PlanPart part) {
    final today = DateUtils.dateOnly(DateTime.now());
    final due = part.due;
    final overdue = !part.done && due != null && due.isBefore(today);
    final dueToday =
        !part.done && due != null && DateUtils.isSameDay(due, today);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Slidable(
          key: ObjectKey(part),
          endActionPane: ActionPane(
            motion: const DrawerMotion(),
            extentRatio: 0.4,
            children: [
              SlidableAction(
                onPressed: (_) => _editPart(part),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                icon: Icons.edit_outlined,
                label: 'Edit',
              ),
              SlidableAction(
                onPressed: (_) => _deletePart(part),
                backgroundColor: AppColors.coral,
                foregroundColor: Colors.white,
                icon: Icons.delete_outline,
                label: 'Delete',
              ),
            ],
          ),
          child: Material(
            color: AppColors.card,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              onTap: () => _togglePart(part),
              child: SizedBox(
                height: 58,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      StepDot(done: part.done),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              part.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: part.done
                                    ? AppColors.muted
                                    : AppColors.text,
                                decoration: part.done
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.muted,
                              ),
                            ),
                            if (due != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                overdue
                                    ? 'Overdue · ${fmtDate(due)}'
                                    : dueToday
                                    ? 'Due today'
                                    : 'Due ${fmtDate(due)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: overdue
                                      ? AppColors.red
                                      : dueToday
                                      ? AppColors.amber
                                      : AppColors.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        '+${Plan.partPoints}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: part.done
                              ? AppColors.greenLight
                              : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = plan.isComplete;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  color: AppColors.card,
                  icon: const Icon(Icons.more_vert),
                  onSelected: (v) =>
                      v == 'edit' ? _editPlan() : _confirmDelete(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit plan')),
                    PopupMenuItem(value: 'delete', child: Text('Delete plan')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              plan.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Tag(plan.category),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${deadlineText(plan)} · ${fmtDateLong(plan.deadline)}',
                    style: TextStyle(fontSize: 12, color: planColor(plan)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${plan.doneCount} / ${plan.parts.length} ',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: done ? AppColors.greenLight : AppColors.text,
                          ),
                        ),
                        const TextSpan(
                          text: 'parts done',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: plan.progress,
                      minHeight: 8,
                      backgroundColor: AppColors.border,
                      color: done ? AppColors.greenLight : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    paceText(plan),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Parts',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: _addPart,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFA5A0FF),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add part'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (plan.parts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(
                  child: Text(
                    'No parts yet. Tap "Add part".',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              ),
            for (final part in plan.parts) _partRow(part),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── part_sheet ─────────────────────────

class PartDraft {
  const PartDraft(this.title, this.due);
  final String title;
  final DateTime? due;
}

class PartSheet extends StatefulWidget {
  const PartSheet({super.key, required this.deadline, this.part});
  final DateTime deadline;
  final PlanPart? part; // null = new part

  static Future<PartDraft?> show(
    BuildContext context, {
    required DateTime deadline,
    PlanPart? part,
  }) {
    return showModalBottomSheet<PartDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99050710),
      builder: (_) => PartSheet(deadline: deadline, part: part),
    );
  }

  @override
  State<PartSheet> createState() => _PartSheetState();
}

class _PartSheetState extends State<PartSheet> {
  late final TextEditingController _title;
  DateTime? _due;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.part?.title ?? '');
    _due = widget.part?.due;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final d = await pickDate(context, _due, widget.deadline);
    if (d != null && mounted) setState(() => _due = d);
  }

  void _save() {
    final t = _title.text.trim();
    if (t.isEmpty) {
      setState(() => _error = 'Enter a name for this part');
      return;
    }
    Navigator.pop(context, PartDraft(t, _due));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.part != null;
    return SheetShell(
      title: editing ? 'Edit Part' : 'New Part',
      subtitle: 'One small step towards the deadline',
      children: [
        sheetLabel('Part name'),
        TextField(
          controller: _title,
          style: const TextStyle(fontSize: 14),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: fieldDec('e.g. Finish week 3 lectures', error: _error),
        ),
        sheetLabel('Due date'),
        InkWell(
          onTap: _pick,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.field,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.event, size: 20),
                const SizedBox(width: 12),
                Text(
                  _due == null ? 'No date' : fmtDateLong(_due!),
                  style: const TextStyle(fontSize: 14),
                ),
                const Spacer(),
                const Text(
                  'Change',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: const Color(0xFF06210F),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.check, size: 18),
            label: Text(editing ? 'Save Part' : 'Add Part'),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── plan_sheet ─────────────────────────

class _PartEdit {
  _PartEdit(this.original, {this.due})
    : controller = TextEditingController(text: original?.title ?? '');
  final PlanPart? original; // keeps the done-state when editing
  final TextEditingController controller;
  DateTime? due;
}

class PlanSheet extends StatefulWidget {
  const PlanSheet({super.key, this.plan});
  final Plan? plan; // null = new plan

  static Future<Plan?> show(BuildContext context, {Plan? plan}) {
    return showModalBottomSheet<Plan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99050710),
      builder: (_) => PlanSheet(plan: plan),
    );
  }

  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  static const _cats = ['Study', 'Health', 'Skill', 'Personal'];

  late final TextEditingController _title;
  late String _category;
  late DateTime _deadline;
  late final List<_PartEdit> _parts;
  final List<TextEditingController> _removed =
      []; // disposed together at the end
  int _splitN = 4;
  String? _titleError;
  String? _partsError;

  @override
  void initState() {
    super.initState();
    final p = widget.plan;
    _title = TextEditingController(text: p?.title ?? '');
    _category = p?.category ?? 'Study';
    _deadline = p?.deadline ?? daysFromToday(7);
    _parts = p == null
        ? <_PartEdit>[]
        : [for (final x in p.parts) _PartEdit(x, due: x.due)];
    if (_parts.isNotEmpty) _splitN = _parts.length < 2 ? 2 : _parts.length;
  }

  @override
  void dispose() {
    _title.dispose();
    for (final e in _parts) {
      e.controller.dispose();
    }
    for (final c in _removed) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = _deadline.isBefore(today) ? _deadline : today;
    final d = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: first,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (d != null && mounted) setState(() => _deadline = d);
  }

  Future<void> _pickPartDate(_PartEdit e) async {
    final d = await pickDate(context, e.due, _deadline);
    if (d != null && mounted) setState(() => e.due = d);
  }

  // Makes N parts and spreads their due dates evenly from today to the deadline.
  // Names the user already typed are kept; the last part is due on the deadline.
  void _splitEvenly() {
    final n = _splitN;
    final today = DateUtils.dateOnly(DateTime.now());
    final diff = DateUtils.dateOnly(_deadline).difference(today).inDays;
    final total = diff < 1 ? 1 : diff;
    setState(() {
      while (_parts.length > n) {
        _removed.add(_parts.removeLast().controller);
      }
      while (_parts.length < n) {
        _parts.add(_PartEdit(null));
      }
      for (var i = 0; i < n; i++) {
        final e = _parts[i];
        if (e.controller.text.trim().isEmpty)
          e.controller.text = 'Part ${i + 1}';
        final d = today.add(Duration(days: (total * (i + 1) + n - 1) ~/ n));
        e.due = d.isAfter(_deadline) ? _deadline : d;
      }
    });
  }

  void _save() {
    final title = _title.text.trim();
    final texts = _parts.map((e) => e.controller.text.trim()).toList();
    final hasPart = texts.any((t) => t.isNotEmpty);
    setState(() {
      _titleError = title.isEmpty ? 'Enter a plan name' : null;
      _partsError = hasPart
          ? null
          : 'Add at least one part (or use Split evenly)';
    });
    if (title.isEmpty || !hasPart) return;

    final parts = <PlanPart>[];
    for (var i = 0; i < _parts.length; i++) {
      if (texts[i].isEmpty) continue;
      final e = _parts[i];
      final due = (e.due != null && e.due!.isAfter(_deadline))
          ? _deadline
          : e.due;
      final o = e.original;
      if (o != null) {
        o.title = texts[i];
        o.due = due;
        parts.add(o);
      } else {
        parts.add(PlanPart(texts[i], due: due));
      }
    }
    Navigator.pop(
      context,
      Plan(
        title: title,
        category: _category,
        deadline: _deadline,
        parts: parts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.plan != null;
    return SheetShell(
      title: editing ? 'Edit Plan' : 'New Plan',
      subtitle: 'Set a deadline and split it into parts',
      children: [
        sheetLabel('Plan name'),
        TextField(
          controller: _title,
          style: const TextStyle(fontSize: 14),
          onChanged: (_) {
            if (_titleError != null) setState(() => _titleError = null);
          },
          decoration: fieldDec('e.g. Complete DL course', error: _titleError),
        ),
        sheetLabel('Category'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _cats)
              PillChip(
                label: c,
                selected: _category == c,
                onTap: () => setState(() => _category = c),
              ),
          ],
        ),
        sheetLabel('Deadline'),
        InkWell(
          onTap: _pickDeadline,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.field,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.event, size: 20),
                const SizedBox(width: 12),
                Text(
                  fmtDateLong(_deadline),
                  style: const TextStyle(fontSize: 14),
                ),
                const Spacer(),
                const Text(
                  'Change',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
        sheetLabel('Parts'),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.field,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Text('Split into', style: TextStyle(fontSize: 13)),
                  IconButton(
                    tooltip: 'Fewer parts',
                    onPressed: _splitN > 2
                        ? () => setState(() => _splitN--)
                        : null,
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  Text(
                    '$_splitN',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: 'More parts',
                    onPressed: _splitN < 30
                        ? () => setState(() => _splitN++)
                        : null,
                    icon: const Icon(Icons.add, size: 18),
                  ),
                  const Text(
                    'parts',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: _splitEvenly,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.call_split, size: 18),
                  label: const Text('Split evenly until deadline'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _parts.length; i++)
          Padding(
            key: ObjectKey(_parts[i]),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _parts[i].controller,
                    style: const TextStyle(fontSize: 14),
                    decoration: fieldDec('Part ${i + 1}'),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _pickPartDate(_parts[i]),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.field,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _parts[i].due == null
                              ? 'Date'
                              : fmtDate(_parts[i].due!),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove part',
                  onPressed: () => setState(
                    () => _removed.add(_parts.removeAt(i).controller),
                  ),
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        if (_partsError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              _partsError!,
              style: const TextStyle(fontSize: 12, color: AppColors.red),
            ),
          ),
        TextButton.icon(
          onPressed: () => setState(() => _parts.add(_PartEdit(null))),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFA5A0FF)),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add part manually'),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: const Color(0xFF06210F),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.check, size: 18),
            label: Text(editing ? 'Save Plan' : 'Create Plan'),
          ),
        ),
      ],
    );
  }
}
