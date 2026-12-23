import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/academic_catalog.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../../core/widgets/nexora_logo.dart';
import '../../workspace/domain/workspace_state.dart';

class HomeDashboardView extends StatelessWidget {
  const HomeDashboardView({
    super.key,
    required this.ws,
    required this.onNavigate,
    required this.onOpenAssignment,
  });

  final WorkspaceState ws;
  final void Function(String page) onNavigate;
  final void Function(List<dynamic> task) onOpenAssignment;

  static String formatDate(String iso, {bool full = false}) {
    final dt = DateTime.tryParse('${iso}T12:00:00');
    if (dt == null) return iso;
    return full
        ? DateFormat('EEEE, d MMMM y').format(dt)
        : DateFormat('d MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final today = WorkspaceState.todayIso();
    final r = ws.roleIndex;
    final subtitle = r == 2
        ? ws.scope
        : r == 1
        ? '${ws.branch} · ${ws.classCode}'
        : '${ws.branch} · Sem ${ws.sem} · ${ws.classCode}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HillsHeroBanner(
          dateLabel: formatDate(today, full: true),
          greeting: 'Hello, ${ws.firstName}',
          subtitle: subtitle,
        ),
        const SizedBox(height: 14),
        if (r == 0)
          _buildStudentHome(context, today)
        else
          _buildStaffHome(context),
      ],
    );
  }

  Widget _buildStudentHome(BuildContext context, String today) {
    final overall = ws.overallAttendancePercent;
    final avgLabel = overall == null ? '—' : '$overall%';
    final pending = ws.pendingTasks;
    final due = _computeStudentDue();
    final money = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    final schedule = _todaySchedule();
    final tests = ws.tests;

    return Column(
      children: [
        // 3-column summary strip matching `.summary` in globals.css
        NexoraCard(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => onNavigate('Attendance'),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: CustomPaint(
                          painter: _RingPainter(percent: overall ?? 0),
                          child: const Center(
                            child: Icon(
                              LucideIcons.calendarCheck,
                              size: 16,
                              color: Color(0xFF265BE2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        avgLabel,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0D1B34),
                        ),
                      ),
                      const Text(
                        'Attendance',
                        style: TextStyle(
                          fontSize: 12,
                          color: NexoraTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, height: 52, color: NexoraTokens.border),
              Expanded(
                child: InkWell(
                  onTap: () => onNavigate('Assignments'),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.clipboardList,
                        size: 28,
                        color: Color(0xFF603CDC),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${pending.length}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0D1B34),
                        ),
                      ),
                      const Text(
                        'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: NexoraTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, height: 52, color: NexoraTokens.border),
              Expanded(
                child: InkWell(
                  onTap: () => onNavigate('Fees'),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.wallet,
                        size: 28,
                        color: Color(0xFF078565),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        money.format(due),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0D1B34),
                        ),
                      ),
                      const Text(
                        'Fees due',
                        style: TextStyle(
                          fontSize: 12,
                          color: NexoraTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NexoraSectionHeader(
                title: 'Today’s classes',
                actionLabel: 'View all',
                onAction: () => onNavigate('Timetable'),
              ),
              if (schedule.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No classes scheduled.',
                    style: TextStyle(color: NexoraTokens.textMuted),
                  ),
                )
              else
                ...schedule.take(2).toList().asMap().entries.map((e) {
                  final x = e.value;
                  return NexoraRowTile(
                    title: x[0],
                    subtitle: '${x[3]} · Until ${x[2]}',
                    leadingTime: x[1],
                    icon: LucideIcons.clock,
                    toneIndex: e.key,
                    onTap: () => onNavigate('Timetable'),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NexoraSectionHeader(
                title: 'Coming up',
                actionLabel: 'View all',
                onAction: () => onNavigate('Test'),
              ),
              if (tests.isNotEmpty)
                NexoraRowTile(
                  title: tests.first['s'].toString(),
                  subtitle:
                      '${tests.first['type']} · ${formatDate(tests.first['when'].toString())}',
                  icon: LucideIcons.graduationCap,
                  toneIndex: 0,
                  onTap: () => onNavigate('Test'),
                ),
              if (pending.isNotEmpty)
                NexoraRowTile(
                  title: pending.first[0].toString(),
                  subtitle: 'Due ${formatDate(pending.first[2].toString())}',
                  icon: LucideIcons.clipboardList,
                  toneIndex: 1,
                  onTap: () => onOpenAssignment(pending.first),
                ),
              if (tests.isEmpty && pending.isEmpty)
                const Text(
                  'Nothing due soon.',
                  style: TextStyle(color: NexoraTokens.textMuted),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStaffHome(BuildContext context) {
    final r = ws.roleIndex;
    final schedule = _todaySchedule();
    final overall = ws.overallAttendancePercent;
    final avgLabel = overall == null ? '—' : '$overall%';

    final cards = r == 1
        ? [
            (
              'My classes',
              '${schedule.length}',
              ws.classCode,
              LucideIcons.school,
              'My Classes',
            ),
            (
              'Students',
              '${ws.roster.length}',
              'Assigned students',
              LucideIcons.users,
              'Student Directory',
            ),
            (
              'To evaluate',
              '${ws.work.where((w) => w.length < 3 || '${w[2]}'.isEmpty).length}',
              'Submissions',
              LucideIcons.bookMarked,
              'Assignments',
            ),
            (
              'Attendance',
              avgLabel,
              'Class average',
              LucideIcons.calendarCheck,
              'Attendance',
            ),
          ]
        : [
            (
              'Students',
              '${ws.roster.length}',
              'Enrolled',
              LucideIcons.users,
              'Student Management',
            ),
            (
              'Teachers',
              '${ws.faculty.length}',
              'Faculty members',
              LucideIcons.graduationCap,
              'Teacher Management',
            ),
            (
              'Departments',
              '${ws.departments.where((d) => ws.scope == AcademicCatalog.scopes[0] || ws.scope.contains('${d[0]}')).length}',
              'Assigned scope',
              LucideIcons.building2,
              'Department Management',
            ),
            (
              'Approvals',
              '${ws.pendingRequests.length}',
              'Pending requests',
              LucideIcons.shieldCheck,
              'Verification Requests',
            ),
          ];

    final quickActions = r == 1
        ? const ['Attendance', 'Marks Management', 'Assignments']
        : const [
            'Verification Requests',
            'Teacher Management',
            'Administrators',
          ];

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.28,
          ),
          itemBuilder: (context, i) {
            final c = cards[i];
            return NexoraStatCard(
              title: c.$1,
              value: c.$2,
              subtitle: c.$3,
              icon: c.$4,
              toneIndex: i,
              onTap: () => onNavigate(c.$5),
            );
          },
        ),
        const SizedBox(height: 14),
        if (r == 2)
          AttendanceByYearCard(ws: ws)
        else
          NexoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NexoraSectionHeader(
                  title: 'Today’s classes',
                  actionLabel: 'View all',
                  onAction: () => onNavigate('Timetable'),
                ),
                if (schedule.isEmpty)
                  const Text(
                    'No classes scheduled.',
                    style: TextStyle(color: NexoraTokens.textMuted),
                  )
                else
                  ...schedule.take(2).toList().asMap().entries.map((e) {
                    final x = e.value;
                    return NexoraRowTile(
                      title: x[0],
                      subtitle: '${x[3]} · Until ${x[2]}',
                      leadingTime: x[1],
                      icon: LucideIcons.clock,
                      toneIndex: e.key,
                      onTap: () => onNavigate('Timetable'),
                    );
                  }),
              ],
            ),
          ),
        const SizedBox(height: 14),
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NexoraSectionHeader(title: 'Quick actions'),
              ...quickActions.asMap().entries.map((e) {
                return NexoraRowTile(
                  title: e.value,
                  subtitle: '',
                  icon: LucideIcons.chevronRight,
                  toneIndex: e.key,
                  onTap: () => onNavigate(e.value),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  List<List<String>> _todaySchedule() {
    const times = [
      ('09:00 AM', '10:00 AM', 'Room 301', 'Prof. A. Deshmukh'),
      ('10:00 AM', '11:00 AM', 'Room 204', 'Prof. S. Kulkarni'),
      ('11:15 AM', '12:15 PM', 'Lab 3', 'Prof. R. Joshi'),
      ('01:15 PM', '02:15 PM', 'Room 105', 'Prof. N. Shah'),
      ('02:15 PM', '03:15 PM', 'Lab 2', 'Prof. M. Rao'),
    ];
    final today = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    if (today.weekday == DateTime.sunday) return const [];
    final subs = ws.subjects;
    final list = List.generate(math.min(subs.length, times.length), (i) {
      final b = subs[(i + today.weekday - 1) % subs.length];
      return [b, times[i].$1, times[i].$2, times[i].$3, times[i].$4];
    });
    if (ws.roleIndex == 1) {
      return list.where((x) => x[4] == 'Prof. A. Deshmukh').toList();
    }
    return list;
  }

  int _computeStudentDue() {
    final idFee = ws.den;
    final plan = ws.plans[idFee] is Map
        ? Map<String, dynamic>.from(ws.plans[idFee] as Map)
        : {'total': 32000, 'parts': 3, 'start': '2026-12-15'};
    final total = (plan['total'] as num?)?.toInt() ?? 32000;
    final parts = (plan['parts'] as num?)?.toInt() ?? 2;
    final start = plan['start']?.toString() ?? '2026-12-15';
    final feeKey = '$idFee-$start-$total-$parts';
    final locked = ws.payments.keys
        .where((k) => k.startsWith('$feeKey-'))
        .map((k) => k.substring(feeKey.length + 1).split('-').first)
        .firstOrNull;
    final split =
        int.tryParse(locked ?? '') ??
        ((ws.splits[feeKey] as num?)?.toInt() ?? 1).clamp(1, 3);
    var due = 0;
    for (var i = 0; i < split; i++) {
      final key = '$feeKey-$split-$i';
      final amt = (total * (i + 1) ~/ split) - (total * i ~/ split);
      if (!ws.payments.containsKey(key)) due += amt;
    }
    final exam = ws.examFee;
    if (exam != null && exam['open'] == true) {
      final exKey = '$idFee-exam-${exam['id']}';
      if (!ws.payments.containsKey(exKey)) {
        due += (exam['amount'] as num?)?.toInt() ?? 0;
      }
    }
    return due;
  }
}

class AttendanceByYearCard extends StatelessWidget {
  const AttendanceByYearCard({super.key, required this.ws, this.yearFilter});

  final WorkspaceState ws;
  final String? yearFilter;

  @override
  Widget build(BuildContext context) {
    final scopeIdx = AcademicCatalog.scopes.indexOf(ws.scope);
    final ys = scopeIdx == 0
        ? [1]
        : scopeIdx > 3
        ? [1, 2, 3, 4]
        : [2, 3];
    const labels = ['First year', 'Second year', 'Third year', 'Fourth year'];

    final students = ws.roster.where((p) {
      return yearFilter == null ||
          yearFilter!.isEmpty ||
          p['year'] == yearFilter;
    }).toList();

    List<String> attendanceFor(Map<String, dynamic> p) {
      final reports = ws.raw['reports'];
      if (reports is! Map) return const [];
      final rep = reports[AcademicCatalog.course(p)];
      if (rep is! Map || rep['roll'] is! Map) return const [];
      final rollMap = rep['roll'] as Map;
      return rollMap.values
          .whereType<Map>()
          .map((m) => m[p['uid']]?.toString())
          .whereType<String>()
          .toList();
    }

    final allEntries = students.expand(attendanceFor).toList();

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NexoraSectionHeader(title: 'Attendance by year'),
          Text(
            '${(yearFilter == null || yearFilter!.isEmpty) ? 'All academic years' : yearFilter} · ${ws.scope}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          _meterRow('Overall', allEntries),
          ...ys.map((y) {
            final yearEntries = students
                .where(
                  (p) =>
                      ((int.tryParse('${p['sem'] ?? 1}') ?? 1) / 2).ceil() == y,
                )
                .expand(attendanceFor)
                .toList();
            return _meterRow(labels[y - 1], yearEntries);
          }),
        ],
      ),
    );
  }

  Widget _meterRow(String label, List<String> values) {
    final present = values.where((v) => v == 'Present').length;
    final pct = values.isEmpty
        ? 'No records'
        : '${(1000 * present / values.length).round() / 10.0}%';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                pct,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF224EC1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: values.isEmpty ? 0 : present / values.length,
              minHeight: 8,
              backgroundColor: const Color(0xFFEEF2FF),
              color: NexoraTokens.primaryBlue,
            ),
          ),
          if (values.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '$present of ${values.length} attendance entries marked present',
              style: const TextStyle(
                fontSize: 12,
                color: NexoraTokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.percent});
  final double percent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFE6EDFA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    final sweep = (percent.clamp(0, 100) / 100) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = const Color(0xFF265BE2)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.2,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.percent != percent;
}
