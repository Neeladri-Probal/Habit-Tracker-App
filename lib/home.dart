import 'package:flutter/material.dart';

import 'core.dart';
import 'partner.dart';
import 'plans.dart';
import 'routine.dart';
import 'shared.dart';
import 'stats.dart';
import 'tasks.dart';

// ───────────────────────── home_shell ─────────────────────────

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  // Each feature owns its own data and actions.
  final _tasks = TaskController();
  final _routines = RoutineController();
  final _plans = PlanController();

  @override
  void dispose() {
    _tasks.dispose();
    _routines.dispose();
    _plans.dispose();
    super.dispose();
  }

  Widget _fabButton(String label, VoidCallback onTap) =>
      FloatingActionButton.extended(
        onPressed: onTap,
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        icon: const Icon(Icons.add, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  // The big action button changes with the tab.
  Widget? _fab(BuildContext context) {
    switch (_tab) {
      case 1:
        return _fabButton('Add Task', () => showTaskEditor(context, _tasks));
      case 2:
        return _fabButton(
          'New Routine',
          () => showRoutineEditor(context, _routines),
        );
      case 3:
        return _fabButton('New Plan', () => showNewPlan(context, _plans));
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild whenever any feature's data changes.
    return ListenableBuilder(
      listenable: Listenable.merge([_tasks, _routines, _plans]),
      builder: (ctx, _) {
        final pages = <Widget>[
          TodayPage(
            tasks: _tasks.tasks,
            onToggle: _tasks.quickToggle,
            onProgress: (t) => showProgressEditor(ctx, _tasks, t),
            bonusPoints: _routines.points + _plans.points,
            onAdd: () => showTaskEditor(ctx, _tasks),
            onGoTab: (i) => setState(() => _tab = i),
          ),
          TasksPage(
            tasks: _tasks.tasks,
            onToggle: _tasks.quickToggle,
            onProgress: (t) => showProgressEditor(ctx, _tasks, t),
            onDelete: _tasks.remove,
            onEdit: (t) => showTaskEditor(ctx, _tasks, edit: t),
          ),
          RoutinePage(
            routines: _routines.routines,
            onToggleStep: _routines.toggleStep,
            onDelete: _routines.remove,
            onEdit: (r) => showRoutineEditor(ctx, _routines, edit: r),
          ),
          PlansPage(
            plans: _plans.plans,
            onOpen: (p) => openPlanDetail(ctx, _plans, p),
          ),
          const PartnerPage(),
          const StatsPage(),
        ];

        return Scaffold(
          drawer: AppDrawer(
            currentTab: _tab,
            points: _tasks.points + _routines.points + _plans.points,
            onSelectTab: (i) => setState(() => _tab = i),
          ),
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _tab, children: pages),
          ),
          floatingActionButton: _fab(ctx),
          bottomNavigationBar: BottomNav(
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
          ),
        );
      },
    );
  }
}

// ───────────────────────── today_page ─────────────────────────

class TodayPage extends StatelessWidget {
  const TodayPage({
    super.key,
    required this.tasks,
    required this.onToggle,
    required this.onProgress,
    required this.bonusPoints,
    required this.onAdd,
    required this.onGoTab,
  });

  final List<Task> tasks;
  final void Function(Task) onToggle, onProgress;
  final int bonusPoints; // points from routines and plans
  final VoidCallback onAdd;
  final ValueChanged<int> onGoTab;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final doneCount = tasks.where((t) => t.isDone).length;
    final missed = tasks.where((t) => t.missed).length;
    final points = tasks.fold<int>(0, (s, t) => s + t.earned) + bonusPoints;
    // Overall % counts partial progress too (done + 50% task = 1.5 tasks).
    final overall = tasks.isEmpty
        ? 0.0
        : tasks.fold<int>(0, (s, t) => s + t.progress) / (tasks.length * 100);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF1B2136),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                fixedSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.menu, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weekdayNames[now.weekday - 1]}, ${now.day} ${monthNames[now.month - 1]}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const Text(
                    "Today's Tasks",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            _PointsPill(points: points),
          ],
        ),
        const SizedBox(height: 18),
        _ProgressCard(
          done: doneCount,
          total: tasks.length,
          overall: overall,
          missed: missed,
          points: points,
        ),
        const SizedBox(height: 20),
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickTile(
                label: 'Add Task',
                icon: Icons.add,
                fg: AppColors.red,
                bg: const Color(0xFF2A1519),
                border: const Color(0xFF6B2B33),
                onTap: onAdd,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickTile(
                label: 'Routine',
                icon: Icons.schedule,
                fg: AppColors.greenLight,
                bg: const Color(0xFF10231A),
                border: const Color(0xFF235A3A),
                onTap: () => onGoTab(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickTile(
                label: 'Plans',
                icon: Icons.flag_outlined,
                fg: AppColors.amber,
                bg: const Color(0xFF2A2010),
                border: const Color(0xFF6B4A18),
                onTap: () => onGoTab(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickTile(
                label: 'Partner',
                icon: Icons.people_outline,
                fg: const Color(0xFFA5A0FF),
                bg: const Color(0xFF1C1A3D),
                border: const Color(0xFF3F3A9A),
                onTap: () => onGoTab(4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's List",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            TextButton(
              onPressed: () => onGoTab(1),
              child: const Text(
                'See all',
                style: TextStyle(fontSize: 12, color: Color(0xFFA5A0FF)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final t in tasks.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TaskTile(
              task: t,
              onToggle: () => onToggle(t),
              onOpen: () => onProgress(t),
            ),
          ),
      ],
    );
  }
}

class _PointsPill extends StatelessWidget {
  const _PointsPill({required this.points});
  final int points;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF1E2440),
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.amber),
        const SizedBox(width: 6),
        Text(
          '$points pts',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.amber,
          ),
        ),
      ],
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.done,
    required this.total,
    required this.overall,
    required this.missed,
    required this.points,
  });
  final int done, total, missed, points;
  final double overall; // 0..1

  static const _light = Color(0xFF86EFAC);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF123524),
        border: Border.all(color: const Color(0xFF2E7D4F)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_outline, size: 14, color: _light),
              SizedBox(width: 6),
              Text(
                "Today's Progress",
                style: TextStyle(color: _light, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$done / $total ',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenLight,
                  ),
                ),
                TextSpan(
                  text: 'tasks done · ${(overall * 100).round()}%',
                  style: const TextStyle(fontSize: 14, color: _light),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: overall,
              minHeight: 8,
              backgroundColor: const Color(0xFF1F4D35),
              color: AppColors.greenLight,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _Stat(
                'Streak',
                '12 days',
              ), // TODO: calculate from saved history
              _Stat('Points today', '+$points'),
              _Stat('Missed', '$missed', color: AppColors.red),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.color = AppColors.text});
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: Color(0xFF86EFAC)),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ],
  );
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.label,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.border,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color fg, bg, border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: bg,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: border),
    ),
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 11, color: fg)),
          ],
        ),
      ),
    ),
  );
}

// ───────────────────────── app drawer ─────────────────────────

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentTab,
    required this.points,
    required this.onSelectTab,
  });
  final int currentTab;
  final int points; // total points from tasks, routines and plans
  final ValueChanged<int> onSelectTab;

  // Same order as the bottom bar.
  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.check_box_outlined, 'Tasks'),
    (Icons.schedule, 'Routine'),
    (Icons.flag_outlined, 'Plans'),
    (Icons.people_outline, 'Partner'),
    (Icons.bar_chart, 'Stats'),
  ];

  void _soon(BuildContext context, String what) {
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what – coming soon')));
  }

  Widget _tile(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool selected = false,
  }) => ListTile(
    selected: selected,
    selectedTileColor: AppColors.navOn,
    selectedColor: Colors.white,
    iconColor: AppColors.muted,
    textColor: AppColors.text,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: Icon(icon),
    title: Text(label),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.nav,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.person_outline, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daily Task',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$points pts',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.amber,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (var i = 0; i < _items.length; i++)
                    _tile(_items[i].$1, _items[i].$2, () {
                      Navigator.pop(context);
                      onSelectTab(i);
                    }, selected: i == currentTab),
                  const Divider(color: AppColors.border, height: 24),
                  _tile(
                    Icons.card_giftcard,
                    'Rewards',
                    () => _soon(context, 'Rewards'),
                  ),
                  _tile(
                    Icons.settings_outlined,
                    'Settings',
                    () => _soon(context, 'Settings'),
                  ),
                  _tile(Icons.info_outline, 'About', () {
                    Navigator.pop(context);
                    showAboutDialog(
                      context: context,
                      applicationName: 'Daily Task',
                      applicationVersion: '1.0.0',
                      applicationLegalese:
                          'Build better habits, one day at a time.',
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
