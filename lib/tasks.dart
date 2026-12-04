import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import 'core.dart';
import 'shared.dart';

// ───────────────────────── task ─────────────────────────

class Task {
  Task({
    required this.title,
    required this.category,
    required this.points,
    this.time,
    this.repeat = 1, // 0 = today only, 1 = every day, 2 = custom
    this.progress = 0,
    this.missed = false,
  });

  String title;
  String category;
  int points; // full points when 100% done
  TimeOfDay? time; // null = all day
  int repeat;
  int progress; // 0..100 = % of the task the user finished
  bool missed;

  bool get isDone => progress >= 100;
  bool get isPartial => progress > 0 && progress < 100;

  // Points are proportional: 50% of a 20-point task = 10 points.
  int get earned => missed ? 0 : (points * progress / 100).round();
}

// ───────────────────────── task_controller ─────────────────────────

/// Owns the task list and every change made to it.
class TaskController extends ChangeNotifier {
  // In-memory sample data. Replace with local DB / Firebase later.
  final List<Task> tasks = [
    Task(
      title: 'Read 20 pages',
      category: 'Study',
      points: 10,
      time: const TimeOfDay(hour: 7, minute: 0),
      progress: 100,
    ),
    Task(
      title: 'Morning workout',
      category: 'Health',
      points: 20,
      time: const TimeOfDay(hour: 6, minute: 30),
      progress: 100,
    ),
    Task(
      title: 'Practice coding 1h',
      category: 'Skill',
      points: 20,
      time: const TimeOfDay(hour: 16, minute: 0),
      progress: 50,
    ),
    Task(
      title: 'Evening journal',
      category: 'Personal',
      points: 5,
      time: const TimeOfDay(hour: 21, minute: 0),
      missed: true,
    ),
    Task(
      title: 'Study Maths 1h',
      category: 'Study',
      points: 20,
      time: const TimeOfDay(hour: 10, minute: 0),
    ),
    Task(title: 'Drink 8 glasses of water', category: 'Health', points: 5),
  ];

  /// Points earned from tasks (partial progress counts proportionally).
  int get points => tasks.fold<int>(0, (sum, t) => sum + t.earned);

  // Tap on the circle = quick tick: not done -> 100%, done -> back to 0%.
  void quickToggle(Task t) {
    t.progress = t.isDone ? 0 : 100;
    t.missed = false;
    notifyListeners();
  }

  // Set how much of the task was done (0-100%), or mark it as missed.
  void setProgress(Task t, int progress, {required bool missed}) {
    t.progress = progress;
    t.missed = missed;
    notifyListeners();
  }

  void add(Task t) {
    tasks.add(t);
    notifyListeners();
  }

  // Copies the edited fields; keeps the task's progress.
  void update(Task target, Task changes) {
    target
      ..title = changes.title
      ..category = changes.category
      ..points = changes.points
      ..time = changes.time
      ..repeat = changes.repeat;
    notifyListeners();
  }

  void remove(Task t) {
    tasks.remove(t);
    notifyListeners();
  }
}

// ───────────────────────── task_flows ─────────────────────────

/// Create a new task, or edit [edit], using the bottom sheet.
Future<void> showTaskEditor(
  BuildContext context,
  TaskController tasks, {
  Task? edit,
}) async {
  final result = await showAppSheet<Task>(
    context,
    (_) => TaskSheet(task: edit),
  );
  if (result == null) return;
  if (edit == null) {
    tasks.add(result);
  } else {
    tasks.update(edit, result);
  }
}

/// Opens the "how much did you finish?" sheet for [task].
Future<void> showProgressEditor(
  BuildContext context,
  TaskController tasks,
  Task task,
) async {
  final result = await showAppSheet<ProgressResult>(
    context,
    (_) => ProgressSheet(task: task),
  );
  if (result == null) return;
  tasks.setProgress(task, result.progress, missed: result.missed);
}

// ───────────────────────── task_tile ─────────────────────────

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onOpen,
    this.onEdit,
    this.onDelete,
  });
  final Task task;
  final VoidCallback onToggle; // quick tick on the circle
  final VoidCallback onOpen; // tap the row to set a percentage
  final VoidCallback?
  onEdit; // when set, the tile shows an Edit item in its menu
  final VoidCallback? onDelete; // same for Delete

  @override
  Widget build(BuildContext context) {
    final done = task.isDone;
    final partial = task.isPartial;
    final missed = task.missed;
    final shownPoints = (done || partial) ? task.earned : task.points;

    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onOpen,
        child: SizedBox(
          height: 62,
          child: Padding(
            padding: const EdgeInsets.only(left: 5, right: 14),
            child: Row(
              children: [
                // 44x44 tap area around the 26px circle
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggle,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(child: _StatusCircle(task)),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: done ? AppColors.muted : AppColors.text,
                          decoration: done ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Tag(task.category),
                          const SizedBox(width: 6),
                          Text(
                            task.time?.format(context) ?? 'All day',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      missed ? 'Missed' : '+$shownPoints',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: missed
                            ? AppColors.red
                            : done
                            ? AppColors.greenLight
                            : partial
                            ? AppColors.amber
                            : AppColors.muted,
                      ),
                    ),
                    if (partial)
                      Text(
                        '${task.progress}%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.amber,
                        ),
                      ),
                  ],
                ),
                if (onEdit != null || onDelete != null)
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
                        v == 'edit' ? onEdit?.call() : onDelete?.call(),
                    itemBuilder: (_) => [
                      if (onEdit != null)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Edit task'),
                            ],
                          ),
                        ),
                      if (onDelete != null)
                        const PopupMenuItem(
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
                                'Delete task',
                                style: TextStyle(color: AppColors.red),
                              ),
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
    );
  }
}

class _StatusCircle extends StatelessWidget {
  const _StatusCircle(this.task);
  final Task task;

  @override
  Widget build(BuildContext context) {
    if (task.isDone) {
      return Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          color: AppColors.green,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, size: 15, color: Color(0xFF06210F)),
      );
    }
    if (task.missed) {
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.red, width: 2),
        ),
        child: const Icon(Icons.close, size: 14, color: AppColors.red),
      );
    }
    if (task.isPartial) {
      // Ring fills up as the percentage grows.
      return SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
          value: task.progress / 100,
          strokeWidth: 3.5,
          backgroundColor: const Color(0xFF3A4363),
          color: AppColors.amber,
        ),
      );
    }
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF3A4363), width: 2),
      ),
    );
  }
}

// ───────────────────────── tasks_page ─────────────────────────

class TasksPage extends StatefulWidget {
  const TasksPage({
    super.key,
    required this.tasks,
    required this.onToggle,
    required this.onProgress,
    required this.onDelete,
    required this.onEdit,
  });

  final List<Task> tasks;
  final void Function(Task) onToggle, onProgress, onDelete, onEdit;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  static const _cats = ['All', 'Study', 'Health', 'Skill', 'Personal'];
  String _cat = 'All';
  int _day = DateTime.now().weekday - 1; // visual selection only for now

  Future<void> _confirmDelete(Task t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete task?'),
        content: Text('"${t.title}" will be removed.'),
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
    if (ok == true) widget.onDelete(t);
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.tasks
        .where((t) => _cat == 'All' || t.category == _cat)
        .toList();
    final done = list.where((t) => t.isDone).length;
    final partial = list.where((t) => t.isPartial).length;
    final missed = list.where((t) => t.missed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Tasks',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            IconButton(
              tooltip: 'Open calendar',
              onPressed: () {}, // TODO: date picker
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1B2136),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                fixedSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.calendar_today_outlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _WeekStrip(selected: _day, onSelect: (i) => setState(() => _day = i)),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in _cats) ...[
                PillChip(
                  label: c,
                  selected: _cat == c,
                  onTap: () => setState(() => _cat = c),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${list.length} tasks · $done done · $partial partial · $missed missed',
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                'No tasks here yet. Tap "Add Task" to create one.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ),
        for (final t in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Slidable(
                key: ObjectKey(t),
                endActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: 0.4,
                  children: [
                    SlidableAction(
                      onPressed: (_) => widget.onEdit(t),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                    ),
                    SlidableAction(
                      onPressed: (_) => _confirmDelete(t),
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                      icon: Icons.delete_outline,
                      label: 'Delete',
                    ),
                  ],
                ),
                child: TaskTile(
                  task: t,
                  onToggle: () => widget.onToggle(t),
                  onOpen: () => widget.onProgress(t),
                  onEdit: () => widget.onEdit(t),
                  onDelete: () => _confirmDelete(t),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          GestureDetector(
            onTap: () => onSelect(i),
            child: Container(
              width: 44,
              height: 62,
              decoration: BoxDecoration(
                color: i == selected ? AppColors.primary : AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    shortDayNames[i],
                    style: TextStyle(
                      fontSize: 11,
                      color: i == selected ? Colors.white : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${monday.add(Duration(days: i)).day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: i == selected ? Colors.white : AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── task_sheet ─────────────────────────

class TaskSheet extends StatefulWidget {
  const TaskSheet({super.key, this.task});
  final Task? task; // null = new task

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  static const _cats = ['Study', 'Health', 'Skill', 'Personal'];
  static const _repeatLabels = ['Today only', 'Every day', 'Custom'];
  static const _levels = [('Easy', 5), ('Medium', 10), ('Hard', 20)];

  late final TextEditingController _name;
  late String _category;
  late int _repeat;
  late int _points;
  late bool _remind;
  late TimeOfDay _time;
  String? _error;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _name = TextEditingController(text: t?.title ?? '');
    _category = t?.category ?? 'Study';
    _repeat = t?.repeat ?? 1;
    _points = t?.points ?? 10;
    _remind = t == null ? true : t.time != null;
    _time = t?.time ?? const TimeOfDay(hour: 7, minute: 0);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    if (!_remind) return;
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a task name');
      return;
    }
    Navigator.pop(
      context,
      Task(
        title: name,
        category: _category,
        points: _points,
        time: _remind ? _time : null,
        repeat: _repeat,
      ),
    );
  }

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

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;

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
                          editing ? 'Edit Task' : 'New Task',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Tick it every day to earn points',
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
                _label('Task name'),
                TextField(
                  controller: _name,
                  style: const TextStyle(fontSize: 14),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: 'e.g. Read 20 pages',
                    hintStyle: const TextStyle(color: AppColors.muted),
                    errorText: _error,
                    filled: true,
                    fillColor: AppColors.field,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    border: _border(AppColors.line),
                    enabledBorder: _border(AppColors.line),
                    focusedBorder: _border(AppColors.primary),
                  ),
                ),
                _label('Category'),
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
                _label('Repeat'),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.field,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < _repeatLabels.length; i++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _repeat = i),
                            child: Container(
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i == _repeat
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                _repeatLabels[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  color: i == _repeat
                                      ? Colors.white
                                      : AppColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _label('Difficulty (points)'),
                Row(
                  children: [
                    for (var i = 0; i < _levels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _points = _levels[i].$2),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _points == _levels[i].$2
                                  ? AppColors.navOn
                                  : AppColors.field,
                              border: Border.all(
                                color: _points == _levels[i].$2
                                    ? AppColors.primary
                                    : AppColors.line,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_levels[i].$1} +${_levels[i].$2}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickTime,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.only(left: 14, right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.field,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_none, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Remind me',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _remind
                                    ? 'Every day at ${_time.format(context)}'
                                    : 'Off',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _remind,
                          onChanged: (v) => setState(() => _remind = v),
                          thumbColor: const WidgetStatePropertyAll(
                            Colors.white,
                          ),
                          trackColor: WidgetStateProperty.resolveWith(
                            (s) => s.contains(WidgetState.selected)
                                ? AppColors.green
                                : AppColors.line,
                          ),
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
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(editing ? 'Save Task' : 'Add Task'),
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

// ───────────────────────── progress_sheet ─────────────────────────

class ProgressResult {
  const ProgressResult(this.progress, {this.missed = false});
  final int progress; // 0..100
  final bool missed;
}

class ProgressSheet extends StatefulWidget {
  const ProgressSheet({super.key, required this.task});
  final Task task;

  @override
  State<ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<ProgressSheet> {
  late int _value;

  @override
  void initState() {
    super.initState();
    _value = widget.task.progress;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final earned = (t.points * _value / 100).round();
    final big = _value == 100
        ? AppColors.greenLight
        : (_value > 0 ? AppColors.amber : AppColors.text);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.line)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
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
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'How much did you finish?',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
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
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '$_value%',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    color: big,
                  ),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppColors.primary,
                  inactiveTrackColor: AppColors.line,
                  thumbColor: Colors.white,
                  overlayColor: const Color(0x335B52F0),
                  trackHeight: 6,
                ),
                child: Slider(
                  value: _value.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20, // 5% steps
                  label: '$_value%',
                  onChanged: (v) => setState(() => _value = v.round()),
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in const [0, 25, 50, 75, 100])
                    PillChip(
                      label: '$p%',
                      selected: _value == p,
                      onTap: () => setState(() => _value = p),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'You earn +$earned of ${t.points} points',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(
                          context,
                          const ProgressResult(0, missed: true),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.red,
                          side: const BorderSide(color: AppColors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Mark as missed'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, ProgressResult(_value)),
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
                        child: const Text('Save'),
                      ),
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
