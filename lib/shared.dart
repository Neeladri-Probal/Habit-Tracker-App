import 'package:flutter/material.dart';

import 'core.dart';

// ───────────────────────── bottom_nav ─────────────────────────

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.check_box_outlined, 'Tasks'),
    (Icons.schedule, 'Routine'),
    (Icons.flag_outlined, 'Plans'),
    (Icons.people_outline, 'Partner'),
    (Icons.bar_chart, 'Stats'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.nav,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < _items.length; i++)
                Material(
                  color: i == index ? AppColors.navOn : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onTap(i),
                    child: SizedBox(
                      width: 54,
                      height: 48,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _items[i].$1,
                            size: 20,
                            color: i == index ? Colors.white : AppColors.muted,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].$2,
                            style: TextStyle(
                              fontSize: 11,
                              color: i == index
                                  ? Colors.white
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── pill_chip ─────────────────────────

class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : const Color(0xFF1B2136),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? Colors.white : AppColors.muted,
        ),
      ),
    ),
  );
}

// ───────────────────────── tag ─────────────────────────

class Tag extends StatelessWidget {
  const Tag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.tagBg,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, color: AppColors.tagText),
    ),
  );
}

// ───────────────────────── step_dot ─────────────────────────

class StepDot extends StatelessWidget {
  const StepDot({required this.done});
  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: done ? AppColors.green : Colors.transparent,
      shape: BoxShape.circle,
      border: Border.all(
        color: done ? AppColors.green : const Color(0xFF3A4363),
        width: 2,
      ),
    ),
    child: done
        ? const Icon(Icons.check, size: 13, color: Color(0xFF06210F))
        : null,
  );
}

// ───────────────────────── sheet_shell ─────────────────────────

InputDecoration fieldDec(String hint, {String? error}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.muted),
    errorText: error,
    filled: true,
    fillColor: AppColors.field,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(AppColors.line),
    enabledBorder: b(AppColors.line),
    focusedBorder: b(AppColors.primary),
  );
}

Widget sheetLabel(String text) => Padding(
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

class SheetShell extends StatelessWidget {
  const SheetShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: const TextStyle(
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
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> pickDate(
  BuildContext context,
  DateTime? current,
  DateTime deadline,
) {
  final today = DateUtils.dateOnly(DateTime.now());
  final first = deadline.isBefore(today) ? deadline : today;
  final last = deadline.isBefore(today) ? today : deadline;
  var initial = DateUtils.dateOnly(current ?? today);
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
  );
}

/// Opens one of the app's bottom sheets and returns what the sheet popped (or null).
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99050710),
    builder: builder,
  );
}

// ───────────────────────── coming_soon ─────────────────────────

class ComingSoon extends StatelessWidget {
  const ComingSoon(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      '$name – coming soon',
      style: const TextStyle(color: AppColors.muted),
    ),
  );
}
