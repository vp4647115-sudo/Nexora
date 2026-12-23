import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/native_services.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class AttendanceView extends ConsumerStatefulWidget {
  const AttendanceView({super.key});

  @override
  ConsumerState<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends ConsumerState<AttendanceView> {
  int _subjectIndex = 0;
  String _day = WorkspaceState.todayIso();
  String _query = '';
  Map<String, Map<String, String>> _localDraft = {};
  Map<String, Map<String, String>> _undoSnapshot = {};
  bool _initializedDraft = false;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    if (!_initializedDraft) {
      _localDraft = _mergeMaps(ws.roll, ws.draftRoll);
      _initializedDraft = true;
    }

    if (ws.roleIndex == 0) {
      return _buildStudentAttendance(ws);
    }
    return _buildTeacherAttendance(ws);
  }

  Map<String, Map<String, String>> _mergeMaps(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  ) {
    final out = <String, Map<String, String>>{};
    for (final src in [a, b]) {
      for (final e in src.entries) {
        if (e.value is Map) {
          out[e.key] = (e.value as Map).map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          );
        }
      }
    }
    return out;
  }

  Widget _buildStudentAttendance(WorkspaceState ws) {
    final overall = ws.overallAttendancePercent;
    final subjects = ws.subjects;

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NexoraSectionHeader(
            title: overall == null
                ? 'Attendance'
                : 'Overall attendance · $overall%',
          ),
          Text(
            'Minimum required attendance is ${ws.minimumAttendance}%.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ...subjects.map((sub) {
            final days = ws.subjectAttendanceDays(sub);
            final present = days.values.where((v) => v == 'Present').length;
            final pct = days.isEmpty
                ? null
                : (1000 * present / days.length).round() / 10.0;
            final belowMin = (pct ?? 100) < ws.minimumAttendance;

            return Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: NexoraTokens.border)),
              ),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        sub,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Text(
                      pct == null ? 'Unmarked' : '$pct%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF234FC2),
                      ),
                    ),
                  ],
                ),
                subtitle: belowMin
                    ? const Text(
                        'Below minimum',
                        style: TextStyle(color: NexoraTokens.errorText),
                      )
                    : null,
                children: [
                  _SubjectMonthCalendar(
                    days: days,
                    today: WorkspaceState.todayIso(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTeacherAttendance(WorkspaceState ws) {
    final subjects = ws.subjects;
    final sub = subjects[_subjectIndex.clamp(0, subjects.length - 1)];
    final lessonKey = '$sub::$_day';
    final records = Map<String, String>.from(
      _localDraft[lessonKey] ?? const {},
    );
    final roster = ws.roster;
    final filtered = roster.where((x) {
      final hay = '${x['name']} ${x['uid']}'.toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).toList();
    final today = WorkspaceState.todayIso();
    final canSubmit =
        roster.isNotEmpty &&
        _day.compareTo(today) <= 0 &&
        !roster.any((p) => !records.containsKey(p['uid']));

    void markAll(String status) {
      NativeServices.instance.hapticLight();
      setState(() {
        _undoSnapshot = _localDraft.map((k, v) => MapEntry(k, Map.from(v)));
        final updated = Map<String, String>.from(records);
        for (final s in filtered) {
          updated[s['uid'].toString()] = status;
        }
        _localDraft[lessonKey] = updated;
      });
    }

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ws.branch} · ${ws.classCode}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _subjectIndex.clamp(0, subjects.length - 1),
            isExpanded: true,
            items: List.generate(
              subjects.length,
              (i) => DropdownMenuItem(value: i, child: Text(subjects[i])),
            ),
            onChanged: (v) {
              if (v != null) setState(() => _subjectIndex = v);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(_day),
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(_day) ?? now,
                      firstDate: DateTime(2024),
                      lastDate: now,
                    );
                    if (picked != null) {
                      setState(
                        () => _day = picked.toIso8601String().substring(0, 10),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Find student'),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => markAll('Present'),
                child: const Text('All present'),
              ),
              OutlinedButton(
                onPressed: () => markAll('Absent'),
                child: const Text('All absent'),
              ),
              OutlinedButton(
                onPressed: _undoSnapshot.isEmpty
                    ? null
                    : () => setState(() {
                        _localDraft = _undoSnapshot;
                        _undoSnapshot = {};
                      }),
                child: const Text('Undo'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No approved students in this class.',
                style: TextStyle(color: NexoraTokens.textMuted),
              ),
            )
          else
            ...filtered.map((s) {
              final uid = s['uid'].toString();
              final status = records[uid];
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFEDF0F5))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['name'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            uid,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    _toggleBtn('Present', status == 'Present', () {
                      NativeServices.instance.hapticSelection();
                      setState(() {
                        _undoSnapshot = _localDraft.map(
                          (k, v) => MapEntry(k, Map.from(v)),
                        );
                        records[uid] = 'Present';
                        _localDraft[lessonKey] = records;
                      });
                    }),
                    const SizedBox(width: 6),
                    _toggleBtn('Absent', status == 'Absent', () {
                      NativeServices.instance.hapticSelection();
                      setState(() {
                        _undoSnapshot = _localDraft.map(
                          (k, v) => MapEntry(k, Map.from(v)),
                        );
                        records[uid] = 'Absent';
                        _localDraft[lessonKey] = records;
                      });
                    }),
                  ],
                ),
              );
            }),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: ws.busy
                      ? null
                      : () => ref
                            .read(workspaceProvider.notifier)
                            .saveKey(
                              'draft',
                              _localDraft,
                              queueIfOffline: true,
                            ),
                  child: const Text('Save draft'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: (!canSubmit || ws.busy)
                      ? null
                      : () => _confirmSubmit(
                          sub,
                          lessonKey,
                          records,
                          roster.length,
                        ),
                  child: const Text('Review and submit'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toggleBtn(String label, bool active, VoidCallback onTap) {
    return SizedBox(
      height: 36,
      child: active
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 36),
              ),
              child: Text(label),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 36),
              ),
              child: Text(label),
            ),
    );
  }

  Future<void> _confirmSubmit(
    String sub,
    String lessonKey,
    Map<String, String> records,
    int totalStudents,
  ) async {
    final presentCount = records.values.where((x) => x == 'Present').length;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Review attendance'),
        content: Text(
          '$sub · $_day\n$presentCount present of $totalStudents students.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final notifier = ref.read(workspaceProvider.notifier);
              final ws = ref.read(workspaceProvider);
              final nextRoll = Map<String, dynamic>.from(ws.roll)
                ..[lessonKey] = records;
              final ok = await notifier.saveKey(
                'roll',
                nextRoll,
                successMessage: 'Attendance submitted',
              );
              if (ok) {
                final rest = Map<String, dynamic>.from(_localDraft)
                  ..remove(lessonKey);
                await notifier.saveKey(
                  'draft',
                  rest,
                  successMessage: 'Attendance submitted',
                );
              }
            },
            child: const Text('Confirm attendance'),
          ),
        ],
      ),
    );
  }
}

class _SubjectMonthCalendar extends StatefulWidget {
  const _SubjectMonthCalendar({required this.days, required this.today});

  final Map<String, String> days;
  final String today;

  @override
  State<_SubjectMonthCalendar> createState() => _SubjectMonthCalendarState();
}

class _SubjectMonthCalendarState extends State<_SubjectMonthCalendar> {
  late DateTime _month = DateTime.parse('${widget.today.substring(0, 7)}-01');
  String? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final monthPrefix = DateFormat('yyyy-MM').format(_month);
    final firstWeekday = _month.weekday % 7; // 0 = Sunday
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final monthVals = widget.days.entries
        .where((e) => e.key.startsWith(monthPrefix))
        .map((e) => e.value)
        .toList();
    final presentCount = monthVals.where((x) => x == 'Present').length;
    final absentCount = monthVals.where((x) => x == 'Absent').length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NexoraTokens.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NexoraTokens.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month - 1, 1);
                  _selectedDay = null;
                }),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat('MMMM y').format(_month),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month + 1, 1);
                  _selectedDay = null;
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
              for (final d in const ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'])
                Center(
                  child: Text(d, style: Theme.of(context).textTheme.bodySmall),
                ),
              for (var i = 0; i < firstWeekday; i++) const SizedBox.shrink(),
              for (var d = 1; d <= daysInMonth; d++)
                _buildDayCell(
                  '$monthPrefix-${d.toString().padLeft(2, '0')}',
                  d,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: NexoraTokens.presentBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$presentCount present',
                  style: const TextStyle(
                    color: NexoraTokens.presentText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: NexoraTokens.absentBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$absentCount absent',
                  style: const TextStyle(
                    color: NexoraTokens.absentText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _selectedDay != null
                  ? '${DateFormat('d MMMM y').format(DateTime.parse(_selectedDay!))} · ${widget.days[_selectedDay!] ?? 'Unmarked'}'
                  : 'Unmarked dates do not affect attendance.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCell(String key, int dayNum) {
    final status = widget.days[key];
    final selected = _selectedDay == key;
    Color bg = Colors.transparent;
    Color fg = const Color(0xFF58687F);
    if (status == 'Present') {
      bg = NexoraTokens.presentBg;
      fg = NexoraTokens.presentText;
    } else if (status == 'Absent') {
      bg = NexoraTokens.absentBg;
      fg = NexoraTokens.absentText;
    }

    return InkWell(
      onTap: () => setState(() => _selectedDay = key),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? Border.all(color: NexoraTokens.primaryBlue, width: 2)
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$dayNum',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
            if (status != null)
              Positioned(
                right: 2,
                bottom: 2,
                child: Icon(
                  status == 'Present' ? Icons.check : Icons.close,
                  size: 10,
                  color: fg,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
