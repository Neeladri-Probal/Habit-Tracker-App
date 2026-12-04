import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import 'core.dart';
import 'shared.dart';

// ───────────────────────── routine ─────────────────────────

enum RoutineSlot { morning, afternoon, evening, night }

extension RoutineSlotX on RoutineSlot {
  String get label => const ['Morning', 'Afternoon', 'Evening', 'Night'][index];
  IconData get icon => const [
    Icons.wb_sunny_outlined,
    Icons.light_mode_outlined,
    Icons.wb_twilight,
    Icons.nightlight_round,
  ][index];
  Color get color => const [
    AppColors.amber,
    Color(0xFFFB923C),
    Color(0xFFA5A0FF),
    Color(0xFF60A5FA),
  ][index];
  Color get tint => const [
    Color(0xFF2A2310),
    Color(0xFF2A1D10),
    Color(0xFF1C1A3D),
    Color(0xFF10203A),
  ][index];
}

class RoutineStep {
  RoutineStep(this.title, {this.done = false, this.start, this.end});
  String title;
  bool done;
  TimeOfDay? start; // optional time window for this step
  TimeOfDay? end;

  bool get hasTime => start != null && end != null;
}

TimeOfDay _hm(int h, int m) => TimeOfDay(hour: h, minute: m);

class Routine {
  Routine({
    required this.name,
    required this.slot,
    required this.startTime,
    required this.endTime,
    required this.steps,
  });

  static const stepPoints = 2; // per finished step
  static const bonusPoints = 10; // extra when every step is finished

  String name;
  RoutineSlot slot;
  TimeOfDay startTime;
  TimeOfDay endTime;
  List<RoutineStep> steps;

  int get durationMinutes => endTime.minutes - startTime.minutes;
  int get doneCount => steps.where((s) => s.done).length;
  bool get isComplete => steps.isNotEmpty && doneCount == steps.length;
  double get progress => steps.isEmpty ? 0 : doneCount / steps.length;
  int get earned => doneCount * stepPoints + (isComplete ? bonusPoints : 0);
}

// ───────────────────────── routine_controller ─────────────────────────

/// Owns the routines and every change made to them.
class RoutineController extends ChangeNotifier {
  // In-memory sample routines. Replace with local DB / Firebase later.
  final List<Routine> routines = [
    Routine(
      name: 'Morning Routine',
      slot: RoutineSlot.morning,
      startTime: const TimeOfDay(hour: 6, minute: 0),
      endTime: const TimeOfDay(hour: 7, minute: 0),
      steps: [
        RoutineStep(
          'Wake up & drink water',
          done: true,
          start: _hm(6, 0),
          end: _hm(6, 10),
        ),
        RoutineStep(
          'Stretch for 10 minutes',
          done: true,
          start: _hm(6, 10),
          end: _hm(6, 20),
        ),
        RoutineStep('Shower and get ready', start: _hm(6, 20), end: _hm(6, 45)),
        RoutineStep('Plan the day', start: _hm(6, 45), end: _hm(7, 0)),
      ],
    ),
    Routine(
      name: 'Study Block',
      slot: RoutineSlot.afternoon,
      startTime: const TimeOfDay(hour: 15, minute: 0),
      endTime: const TimeOfDay(hour: 16, minute: 30),
      steps: [
        RoutineStep('Review class notes', start: _hm(15, 0), end: _hm(15, 30)),
        RoutineStep(
          'Solve practice problems',
          start: _hm(15, 30),
          end: _hm(16, 15),
        ),
        RoutineStep('Revise flashcards', start: _hm(16, 15), end: _hm(16, 30)),
      ],
    ),
    Routine(
      name: 'Night Routine',
      slot: RoutineSlot.night,
      startTime: const TimeOfDay(hour: 22, minute: 0),
      endTime: const TimeOfDay(hour: 23, minute: 0),
      steps: [
        RoutineStep(
          'Keep the phone away from bed',
          start: _hm(22, 0),
          end: _hm(22, 5),
        ),
        RoutineStep(
          'Write a short journal',
          start: _hm(22, 5),
          end: _hm(22, 30),
        ),
        RoutineStep('Sleep by 11 PM', start: _hm(22, 30), end: _hm(23, 0)),
      ],
    ),
  ];

  /// Points earned from routines (steps + completion bonus).
  int get points => routines.fold<int>(0, (sum, r) => sum + r.earned);

  void toggleStep(RoutineStep step) {
    step.done = !step.done;
    notifyListeners();
  }

  void add(Routine r) {
    routines.add(r);
    notifyListeners();
  }

  void update(Routine target, Routine changes) {
    target
      ..name = changes.name
      ..slot = changes.slot
      ..startTime = changes.startTime
      ..endTime = changes.endTime
      ..steps = changes.steps;
    notifyListeners();
  }

  void remove(Routine r) {
    routines.remove(r);
    notifyListeners();
  }
}

// ───────────────────────── routine_flows ─────────────────────────

/// Create a new routine, or edit [edit], using the bottom sheet.
Future<void> showRoutineEditor(
  BuildContext context,
  RoutineController routines, {
  Routine? edit,
}) async {
  final result = await showAppSheet<Routine>(
    context,
    (_) => RoutineSheet(routine: edit),
  );
  if (result == null) return;
  if (edit == null) {
    routines.add(result);
  } else {
    routines.update(edit, result);
  }
}

// ───────────────────────── routine_page ─────────────────────────

class RoutinePage extends StatelessWidget {
  const RoutinePage({
    super.key,
    required this.routines,
    required this.onToggleStep,
    required this.onDelete,
    required this.onEdit,
  });

  final List<Routine> routines;
  final void Function(RoutineStep) onToggleStep;
  final void Function(Routine) onDelete, onEdit;

  // Used by the swipe action and by the card's menu.
  Future<void> _confirmDelete(BuildContext context, Routine r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete routine?'),
        content: Text(
          '"${r.name}" and its ${plural(r.steps.length, 'step')} will be removed.',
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
    if (ok == true) onDelete(r);
  }

  @override
  Widget build(BuildContext context) {
    const lav = Color(0xFFA5A0FF);
    final sorted = [...routines]
      ..sort((a, b) => a.startTime.minutes.compareTo(b.startTime.minutes));
    final complete = routines.where((r) => r.isComplete).length;
    final totalSteps = routines.fold<int>(0, (s, r) => s + r.steps.length);
    final doneSteps = routines.fold<int>(0, (s, r) => s + r.doneCount);
    final points = routines.fold<int>(0, (s, r) => s + r.earned);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
      children: [
        const Text(
          'Routines',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const Text(
          'Small steps, every day',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1A3D),
            border: Border.all(color: const Color(0xFF3F3A9A)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.repeat, size: 14, color: lav),
                  SizedBox(width: 6),
                  Text(
                    "Today's Routines",
                    style: TextStyle(color: lav, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$complete / ${routines.length} ',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(
                      text: 'complete',
                      style: TextStyle(fontSize: 14, color: lav),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: totalSteps == 0 ? 0 : doneSteps / totalSteps,
                  minHeight: 8,
                  backgroundColor: AppColors.tagBg,
                  color: lav,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$doneSteps of $totalSteps steps done · +$points pts',
                style: const TextStyle(fontSize: 12, color: lav),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (routines.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                'No routines yet. Tap "New Routine" to build one.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ),
        for (final r in sorted)
          Padding(
            key: ObjectKey(r),
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Slidable(
                endActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: 0.4,
                  children: [
                    SlidableAction(
                      onPressed: (_) => onEdit(r),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                    ),
                    SlidableAction(
                      onPressed: (_) => _confirmDelete(context, r),
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                      icon: Icons.delete_outline,
                      label: 'Delete',
                    ),
                  ],
                ),
                child: _RoutineCard(
                  routine: r,
                  onToggleStep: onToggleStep,
                  onEdit: () => onEdit(r),
                  onDelete: () => _confirmDelete(context, r),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RoutineCard extends StatefulWidget {
  const _RoutineCard({
    required this.routine,
    required this.onToggleStep,
    required this.onEdit,
    required this.onDelete,
  });
  final Routine routine;
  final void Function(RoutineStep) onToggleStep;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends State<_RoutineCard> {
  late bool _open = !widget.routine.isComplete;

  @override
  Widget build(BuildContext context) {
    final r = widget.routine;
    final done = r.isComplete;

    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: r.slot.tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(r.slot.icon, size: 20, color: r.slot.color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${r.startTime.format(context)} – ${r.endTime.format(context)} · ${r.steps.length} steps',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Edit or delete',
                        color: AppColors.card,
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert,
                          size: 20,
                          color: AppColors.muted,
                        ),
                        onSelected: (v) =>
                            v == 'edit' ? widget.onEdit() : widget.onDelete(),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 10),
                                Text('Edit routine'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.red,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Delete routine',
                                  style: TextStyle(color: AppColors.red),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        done
                            ? '+${r.earned}'
                            : '${r.doneCount}/${r.steps.length}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: done
                              ? AppColors.greenLight
                              : (r.doneCount > 0
                                    ? AppColors.amber
                                    : AppColors.muted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _open ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: r.progress,
                      minHeight: 6,
                      backgroundColor: AppColors.border,
                      color: done ? AppColors.greenLight : r.slot.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_open) ...[
            const Divider(height: 1, color: AppColors.border),
            for (final s in r.steps)
              InkWell(
                onTap: () => widget.onToggleStep(s),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 46),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        StepDot(done: s.done),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: s.done
                                      ? AppColors.muted
                                      : AppColors.text,
                                  decoration: s.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: AppColors.muted,
                                ),
                              ),
                              if (s.hasTime)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '${s.start!.format(context)} – ${s.end!.format(context)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── routine_sheet ─────────────────────────

class _StepEdit {
  _StepEdit(this.original)
    : controller = TextEditingController(text: original?.title ?? ''),
      start = original?.start,
      end = original?.end;
  final RoutineStep? original; // keeps the done-state when editing
  final TextEditingController controller;
  TimeOfDay? start;
  TimeOfDay? end;
}

class RoutineSheet extends StatefulWidget {
  const RoutineSheet({super.key, this.routine});
  final Routine? routine; // null = new routine

  @override
  State<RoutineSheet> createState() => _RoutineSheetState();
}

class _RoutineSheetState extends State<RoutineSheet> {
  static const _defaultHours = [6, 15, 18, 22]; // per slot

  late final TextEditingController _name;
  late RoutineSlot _slot;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late final List<_StepEdit> _steps;
  final List<TextEditingController> _removed =
      []; // disposed together at the end
  bool _timeTouched = false;
  String? _nameError;
  String? _stepsError;

  @override
  void initState() {
    super.initState();
    final r = widget.routine;
    _name = TextEditingController(text: r?.name ?? '');
    _slot = r?.slot ?? RoutineSlot.morning;
    _start = r?.startTime ?? const TimeOfDay(hour: 6, minute: 0);
    _end = r?.endTime ?? const TimeOfDay(hour: 7, minute: 0);
    _timeTouched = r != null;
    _steps = r == null
        ? [_StepEdit(null), _StepEdit(null)]
        : [for (final s in r.steps) _StepEdit(s)];
  }

  @override
  void dispose() {
    _name.dispose();
    for (final e in _steps) {
      e.controller.dispose();
    }
    for (final c in _removed) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await showTimePicker(context: context, initialTime: _start);
    if (picked == null || !mounted) return;
    setState(() {
      _start = picked;
      _timeTouched = true;
      // keep the end after the start (default: 1 hour later)
      if (_end.minutes <= _start.minutes) {
        _end = timeFromMinutes(_start.minutes + 60);
      }
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showTimePicker(context: context, initialTime: _end);
    if (picked == null || !mounted) return;
    setState(() {
      _end = picked;
      _timeTouched = true;
    });
  }

  Future<void> _pickStepTime(_StepEdit e, {required bool isStart}) async {
    final initial = (isStart ? e.start : e.end) ?? (isStart ? _start : _end);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        e.start = picked;
        // default the end to 15 minutes later when it is missing or too early
        if (e.end == null || e.end!.minutes <= picked.minutes) {
          e.end = timeFromMinutes(picked.minutes + 15);
        }
      } else {
        e.end = picked;
        e.start ??= timeFromMinutes(picked.minutes - 15);
      }
    });
  }

  bool _stepBad(_StepEdit e) =>
      e.start != null && e.end != null && e.end!.minutes <= e.start!.minutes;

  // Red = must fix (blocks saving). Amber = just a warning.
  String? _stepIssue(_StepEdit e) {
    final a = e.start, b = e.end;
    if (a == null || b == null) return null;
    if (b.minutes <= a.minutes) return 'End must be after start';
    if (a.minutes < _start.minutes || b.minutes > _end.minutes) {
      return 'Outside the routine time';
    }
    return null;
  }

  // Splits the routine's start-end window evenly between the steps.
  void _spreadTimes() {
    final filled = _steps
        .where((e) => e.controller.text.trim().isNotEmpty)
        .toList();
    final total = _end.minutes - _start.minutes;
    if (filled.isEmpty || total <= 0) return;
    final n = filled.length;
    setState(() {
      for (var i = 0; i < n; i++) {
        filled[i].start = timeFromMinutes(_start.minutes + total * i ~/ n);
        filled[i].end = timeFromMinutes(_start.minutes + total * (i + 1) ~/ n);
      }
    });
  }

  Widget _stepTimeChip({
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
  }) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.field,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.schedule, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                time == null ? '$label time' : '$label ${time.format(context)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: time == null ? AppColors.muted : AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _save() {
    final name = _name.text.trim();
    final texts = _steps.map((e) => e.controller.text.trim()).toList();
    final hasStep = texts.any((t) => t.isNotEmpty);
    final badStep = _steps.any(_stepBad);
    setState(() {
      _nameError = name.isEmpty ? 'Enter a routine name' : null;
      _stepsError = !hasStep
          ? 'Add at least one step'
          : (badStep ? 'Fix the step times marked in red' : null);
    });
    if (name.isEmpty || !hasStep || badStep || _end.minutes <= _start.minutes)
      return;

    final steps = <RoutineStep>[];
    for (var i = 0; i < _steps.length; i++) {
      if (texts[i].isEmpty) continue;
      final e = _steps[i];
      final o = e.original;
      if (o != null) {
        o.title = texts[i];
        o.start = e.start;
        o.end = e.end;
        steps.add(o);
      } else {
        steps.add(RoutineStep(texts[i], start: e.start, end: e.end));
      }
    }
    Navigator.pop(
      context,
      Routine(
        name: name,
        slot: _slot,
        startTime: _start,
        endTime: _end,
        steps: steps,
      ),
    );
  }

  Widget _timeField(String label, TimeOfDay t, VoidCallback onTap) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      const SizedBox(height: 4),
      InkWell(
        onTap: onTap,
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
              const Icon(Icons.schedule, size: 18),
              const SizedBox(width: 10),
              Text(t.format(context), style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
    ),
  );

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c),
  );

  InputDecoration _dec(String hint, {String? error}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.muted),
    errorText: error,
    filled: true,
    fillColor: AppColors.field,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: _border(AppColors.line),
    enabledBorder: _border(AppColors.line),
    focusedBorder: _border(AppColors.primary),
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.routine != null;
    final dur = _end.minutes - _start.minutes;
    final badTime = dur <= 0;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.line)),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A4363),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing ? 'Edit Routine' : 'New Routine',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Build a daily flow, step by step',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF1E2440),
                        fixedSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
                _label('Routine name'),
                TextField(
                  controller: _name,
                  style: const TextStyle(fontSize: 14),
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                  decoration: _dec('e.g. Morning Routine', error: _nameError),
                ),
                _label('Time of day'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in RoutineSlot.values)
                      PillChip(
                        label: s.label,
                        selected: _slot == s,
                        onTap: () => setState(() {
                          _slot = s;
                          if (!_timeTouched) {
                            _start = TimeOfDay(
                              hour: _defaultHours[s.index],
                              minute: 0,
                            );
                            _end = TimeOfDay(
                              hour: _defaultHours[s.index] + 1,
                              minute: 0,
                            );
                          }
                        }),
                      ),
                  ],
                ),
                _label('Time'),
                Row(
                  children: [
                    Expanded(child: _timeField('Start', _start, _pickStart)),
                    const SizedBox(width: 12),
                    Expanded(child: _timeField('End', _end, _pickEnd)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    badTime
                        ? 'End time must be after the start time'
                        : 'Duration: ${durationLabel(dur)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: badTime ? AppColors.red : AppColors.muted,
                    ),
                  ),
                ),
                _label('Steps'),
                for (var i = 0; i < _steps.length; i++)
                  Padding(
                    key: ObjectKey(_steps[i]),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _steps[i].controller,
                                style: const TextStyle(fontSize: 14),
                                decoration: _dec('Step ${i + 1}'),
                              ),
                            ),
                            if (_steps.length > 1)
                              IconButton(
                                tooltip: 'Remove step',
                                onPressed: () => setState(() {
                                  _removed.add(_steps.removeAt(i).controller);
                                }),
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 20,
                                  color: AppColors.muted,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _stepTimeChip(
                              label: 'Start',
                              time: _steps[i].start,
                              onTap: () =>
                                  _pickStepTime(_steps[i], isStart: true),
                            ),
                            const SizedBox(width: 8),
                            _stepTimeChip(
                              label: 'End',
                              time: _steps[i].end,
                              onTap: () =>
                                  _pickStepTime(_steps[i], isStart: false),
                            ),
                            if (_steps[i].start != null ||
                                _steps[i].end != null)
                              IconButton(
                                tooltip: 'Clear step time',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() {
                                  _steps[i].start = null;
                                  _steps[i].end = null;
                                }),
                                icon: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: AppColors.muted,
                                ),
                              ),
                          ],
                        ),
                        if (_stepIssue(_steps[i]) != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _stepIssue(_steps[i])!,
                              style: TextStyle(
                                fontSize: 11,
                                color: _stepBad(_steps[i])
                                    ? AppColors.red
                                    : AppColors.amber,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_stepsError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      _stepsError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _steps.add(_StepEdit(null))),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFA5A0FF),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add step'),
                    ),
                    TextButton.icon(
                      onPressed: _spreadTimes,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFA5A0FF),
                      ),
                      icon: const Icon(Icons.auto_fix_high, size: 18),
                      label: const Text('Spread times evenly'),
                    ),
                  ],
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
                    label: Text(editing ? 'Save Routine' : 'Create Routine'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
