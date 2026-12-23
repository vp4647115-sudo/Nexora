import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';

class TimetableView extends StatefulWidget {
  const TimetableView({super.key, required this.ws});

  final WorkspaceState ws;

  @override
  State<TimetableView> createState() => _TimetableViewState();
}

class _TimetableViewState extends State<TimetableView> {
  String _day = WorkspaceState.todayIso();

  @override
  Widget build(BuildContext context) {
    final today = WorkspaceState.todayIso();
    final dateObj = DateTime.parse('${_day}T12:00:00Z');
    final weekday = dateObj.weekday; // 1 = Mon .. 7 = Sun

    String shift(int days) =>
        dateObj.add(Duration(days: days)).toIso8601String().substring(0, 10);

    final subs = widget.ws.subjects;
    const times = [
      ('09:00 AM', '10:00 AM', 'Room 301', 'Prof. A. Deshmukh'),
      ('10:00 AM', '11:00 AM', 'Room 204', 'Prof. S. Kulkarni'),
      ('11:15 AM', '12:15 PM', 'Lab 3', 'Prof. R. Joshi'),
      ('01:15 PM', '02:15 PM', 'Room 105', 'Prof. N. Shah'),
      ('02:15 PM', '03:15 PM', 'Lab 2', 'Prof. M. Rao'),
    ];
    var entries = weekday == DateTime.sunday
        ? <List<String>>[]
        : List.generate(math.min(subs.length, times.length), (i) {
            final b = subs[(i + weekday - 1) % subs.length];
            return [b, times[i].$1, times[i].$2, times[i].$3, times[i].$4];
          });
    if (widget.ws.roleIndex == 1) {
      entries = entries.where((x) => x[4] == 'Prof. A. Deshmukh').toList();
    }

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _day = shift(-7)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat('MMMM y').format(dateObj),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _day = shift(7)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(7, (i) {
              final d = shift(i - (weekday - 1));
              final selected = d == _day;
              final numLabel = int.parse(d.substring(8, 10)).toString();
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _day = d),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? NexoraTokens.primaryButtonBlue
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'MTWTFSS'[i],
                          style: TextStyle(
                            fontSize: 11.5,
                            color: selected
                                ? Colors.white70
                                : NexoraTokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          numLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: selected
                                ? Colors.white
                                : NexoraTokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          if (_day != today)
            TextButton(
              onPressed: () => setState(() => _day = today),
              child: const Text('Today'),
            ),
          const SizedBox(height: 6),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No classes scheduled.',
                style: TextStyle(color: NexoraTokens.textMuted),
              ),
            )
          else
            ...entries.asMap().entries.map((e) {
              final x = e.value;
              return NexoraRowTile(
                title: x[0],
                subtitle: '${x[3]} · Until ${x[2]}',
                leadingTime: x[1],
                icon: LucideIcons.clock,
                toneIndex: e.key,
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Lecture details'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            x[0],
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text('${x[1]} – ${x[2]}'),
                          Text(x[3]),
                          Text(x[4]),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
        ],
      ),
    );
  }
}

class AcademicCalendarView extends StatefulWidget {
  const AcademicCalendarView({super.key, required this.ws});

  final WorkspaceState ws;

  @override
  State<AcademicCalendarView> createState() => _AcademicCalendarViewState();
}

class _AcademicCalendarViewState extends State<AcademicCalendarView> {
  String _day = WorkspaceState.todayIso();

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.parse('${_day.substring(0, 7)}-01');
    final prefix = DateFormat('yyyy-MM').format(dt);
    final firstWeekday = dt.weekday % 7;
    final daysInMonth = DateTime(dt.year, dt.month + 1, 0).day;
    final dayEvents = widget.ws.events
        .where((e) => e.length >= 2 && e[1].toString() == _day)
        .map((e) => e[0].toString())
        .toList();

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NexoraSectionHeader(title: 'Academic calendar'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  final prev = DateTime(dt.year, dt.month - 1, 1);
                  _day = DateFormat('yyyy-MM-dd').format(prev);
                }),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat('MMMM y').format(dt),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: () => setState(() {
                  final next = DateTime(dt.year, dt.month + 1, 1);
                  _day = DateFormat('yyyy-MM-dd').format(next);
                }),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              for (final s in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Center(
                  child: Text(s, style: Theme.of(context).textTheme.bodySmall),
                ),
              for (var i = 0; i < firstWeekday; i++) const SizedBox.shrink(),
              for (var d = 1; d <= daysInMonth; d++)
                Builder(
                  builder: (context) {
                    final key = '$prefix-${d.toString().padLeft(2, '0')}';
                    final isSel = key == _day;
                    final hasEvent = widget.ws.events.any(
                      (e) => e.length >= 2 && e[1].toString() == key,
                    );
                    return InkWell(
                      onTap: () => setState(() => _day = key),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSel
                              ? NexoraTokens.primaryButtonBlue
                              : hasEvent
                              ? NexoraTokens.selectedSurface
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$d',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isSel
                                ? Colors.white
                                : hasEvent
                                ? NexoraTokens.primaryBlue
                                : NexoraTokens.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${DateFormat('d MMM').format(DateTime.parse(_day))} · ${dayEvents.isEmpty ? 'No events' : dayEvents.join(', ')}',
            style: const TextStyle(color: NexoraTokens.textMuted),
          ),
        ],
      ),
    );
  }
}
