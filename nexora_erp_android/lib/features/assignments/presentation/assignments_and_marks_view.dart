import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/academic_catalog.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class AssignmentsView extends ConsumerStatefulWidget {
  const AssignmentsView({super.key});

  @override
  ConsumerState<AssignmentsView> createState() => _AssignmentsViewState();
}

class _AssignmentsViewState extends ConsumerState<AssignmentsView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    if (ws.roleIndex == 0) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: NexoraTokens.tabsBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [_tabBtn('Assignments', 0), _tabBtn('Marks', 1)],
            ),
          ),
          const SizedBox(height: 14),
          if (_tab == 0) _buildAssignmentsList(ws) else const ResultsView(),
        ],
      );
    }
    return _buildAssignmentsList(ws);
  }

  Widget _tabBtn(String label, int idx) {
    final selected = _tab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = idx),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? NexoraTokens.primaryBlue
                  : NexoraTokens.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAssignmentsList(WorkspaceState ws) {
    final isTeacher = ws.roleIndex == 1;
    final pending = ws.pendingTasks;
    final today = WorkspaceState.todayIso();
    final tomorrow = WorkspaceState.dateOffset(1);

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isTeacher) ...[
            const NexoraSectionHeader(title: 'Recent submissions'),
            ElevatedButton.icon(
              onPressed: () => _openCreateAssignment(ws),
              icon: const Icon(Icons.add),
              label: const Text('Create assignment'),
            ),
            const SizedBox(height: 10),
            if (ws.work.isEmpty)
              const Text(
                'No submissions yet.',
                style: TextStyle(color: NexoraTokens.textMuted),
              )
            else
              ...ws.work.asMap().entries.map((e) {
                final w = e.value;
                final reviewed = w.length > 2 && '${w[2]}'.isNotEmpty;
                return NexoraRowTile(
                  title: '${w[0]}',
                  subtitle: '${w[1]}',
                  icon: LucideIcons.fileText,
                  toneIndex: e.key,
                  badge: reviewed ? 'Reviewed' : 'Review',
                  badgeTone: reviewed ? 2 : 1,
                  onTap: () => _openEvaluate(ws, w),
                );
              }),
            const Divider(height: 24),
          ],
          ...ws.tasks.asMap().entries.map((e) {
            final t = e.value;
            final isPending = pending.contains(t);
            final due = t[2].toString();
            final badge = !isPending
                ? 'Submitted'
                : due == today
                ? 'Today'
                : due == tomorrow
                ? 'Tomorrow'
                : due;
            final badgeTone = !isPending
                ? 2
                : due == today
                ? 4
                : due == tomorrow
                ? 3
                : 0;
            return NexoraRowTile(
              title: t[0].toString(),
              subtitle: t[1].toString(),
              icon: LucideIcons.fileText,
              toneIndex: e.key % 4,
              badge: badge,
              badgeTone: badgeTone,
              onTap: () => openAssignmentSheet(context, ref, ws, t),
            );
          }),
          if (!isTeacher && pending.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'All assignments submitted.',
                style: TextStyle(color: NexoraTokens.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  void _openCreateAssignment(WorkspaceState ws) {
    final subjects = ws.subjects;
    var sub = subjects.first;
    var unit = 1;
    final titleCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: WorkspaceState.dateOffset(3));
    final bodyCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            24 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create assignment',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: sub,
                  isExpanded: true,
                  items: subjects
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setModal(() => sub = v ?? sub),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: unit,
                  items: [1, 2, 3, 4]
                      .map(
                        (u) =>
                            DropdownMenuItem(value: u, child: Text('Unit $u')),
                      )
                      .toList(),
                  onChanged: (v) => setModal(() => unit = v ?? unit),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Due Date'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 3)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      dateCtrl.text = picked.toIso8601String().substring(0, 10);
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Instructions'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty ||
                          bodyCtrl.text.trim().isEmpty) {
                        return;
                      }
                      Navigator.pop(ctx);
                      await ref.read(workspaceProvider.notifier).saveKey(
                        'tasks',
                        [
                          [
                            titleCtrl.text.trim(),
                            sub,
                            dateCtrl.text,
                            'Unit $unit · ${bodyCtrl.text.trim()}',
                            ws.classScopeKey,
                          ],
                          ...ws.allTasks,
                        ],
                        successMessage: 'Assignment published',
                      );
                    },
                    child: const Text('Publish'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEvaluate(WorkspaceState ws, List<dynamic> w) {
    final ctrl = TextEditingController(
      text: w.length > 2 ? w[2].toString() : '',
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Evaluate · ${w[0]}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('${w[1]}', style: const TextStyle(height: 1.45)),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Feedback'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final updated = ws.allWork
                      .map(
                        (x) => x == w
                            ? [x[0], x[1], ctrl.text.trim(), ws.classScopeKey]
                            : x,
                      )
                      .toList();
                  await ref
                      .read(workspaceProvider.notifier)
                      .saveKey(
                        'work',
                        updated,
                        successMessage: 'Feedback returned',
                      );
                },
                child: const Text('Return feedback'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void openAssignmentSheet(
  BuildContext context,
  WidgetRef ref,
  WorkspaceState ws,
  List<dynamic> item,
) {
  final isStudent = ws.roleIndex == 0;
  final isPending = ws.pendingTasks.any((t) => t[0] == item[0]);
  final existing = ws.work.where((w) => w[0] == item[0]).firstOrNull;
  final answerCtrl = TextEditingController();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        24 + MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item[0].toString(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${item[1]} · Due ${item[2]}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(item[3].toString(), style: const TextStyle(height: 1.45)),
          const SizedBox(height: 16),
          if (isStudent && isPending) ...[
            TextField(
              controller: answerCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Answer'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (answerCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  await ref.read(workspaceProvider.notifier).saveKey('work', [
                    [item[0], answerCtrl.text.trim(), '', ws.classScopeKey],
                    ...ws.allWork,
                  ], successMessage: 'Assignment submitted');
                },
                child: const Text('Submit assignment'),
              ),
            ),
          ] else if (isStudent && existing != null)
            Text(
              'Submitted · ${existing.skip(1).where((e) => '$e'.isNotEmpty).join(' · ')}',
              style: const TextStyle(
                color: NexoraTokens.toneGreen,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    ),
  );
}

class ResultsView extends ConsumerStatefulWidget {
  const ResultsView({super.key});

  @override
  ConsumerState<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends ConsumerState<ResultsView> {
  int _subject = -1;
  int _unit = 1;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final subjects = ws.subjects;

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NexoraSectionHeader(title: 'Class test marks'),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _subject,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: -1,
                      child: Text('All subjects'),
                    ),
                    ...List.generate(
                      subjects.length,
                      (i) =>
                          DropdownMenuItem(value: i, child: Text(subjects[i])),
                    ),
                  ],
                  onChanged: (v) => setState(() => _subject = v ?? -1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _unit,
                  items: [1, 2, 3, 4]
                      .map(
                        (u) =>
                            DropdownMenuItem(value: u, child: Text('Unit $u')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _unit = v ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(subjects.length, (i) {
            if (_subject >= 0 && _subject != i) return const SizedBox.shrink();
            final sub = subjects[i];
            final scoresMap = ws.scores['$sub::$_unit'];
            final marks =
                (scoresMap is Map ? scoresMap[ws.den] : null) as List?;
            final sum = marks != null ? AcademicCatalog.total(marks) : null;

            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: _subject == i,
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      sub,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    sum != null ? '$sum / 30' : 'Not published',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF234FC2),
                    ),
                  ),
                ],
              ),
              subtitle: sum != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(
                        value: sum / 30,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFEEF2FF),
                      ),
                    )
                  : null,
              children: [
                if (marks != null)
                  PaperBreakdown(marks: marks)
                else
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Your teacher has not published marks for this unit.',
                      style: TextStyle(color: NexoraTokens.textMuted),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class PaperBreakdown extends StatelessWidget {
  const PaperBreakdown({super.key, required this.marks});

  final List<dynamic> marks;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NexoraTokens.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NexoraTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '10 questions · 30 marks',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          ...List.generate(AcademicCatalog.limits.length, (i) {
            final val = i < marks.length ? marks[i] : 0;
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFDFE6EF))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Question ${i + 1}'),
                  Text(
                    '$val / ${AcademicCatalog.limits[i]}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: NexoraTokens.primaryBlue,
                  fontSize: 16,
                ),
              ),
              Text(
                '${AcademicCatalog.total(marks)} / 30',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: NexoraTokens.primaryBlue,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MarksManagementView extends ConsumerStatefulWidget {
  const MarksManagementView({super.key});

  @override
  ConsumerState<MarksManagementView> createState() =>
      _MarksManagementViewState();
}

class _MarksManagementViewState extends ConsumerState<MarksManagementView> {
  int _subject = 0;
  int _unit = 1;
  String? _learnerUid;
  final Map<String, List<int>> _localGrades = {};

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final subjects = ws.subjects;
    final sub = subjects[_subject.clamp(0, subjects.length - 1)];
    final roster = ws.roster;
    final who =
        roster.where((x) => x['uid'] == _learnerUid).firstOrNull ??
        roster.firstOrNull;
    final paperKey = '$sub::$_unit';

    List<int> currentMarks() {
      if (who == null) return List.filled(10, 0);
      final uid = who['uid'].toString();
      final localKey = '$paperKey::$uid';
      if (_localGrades.containsKey(localKey)) return _localGrades[localKey]!;
      final server = ws.scores[paperKey] is Map
          ? (ws.scores[paperKey] as Map)[uid]
          : null;
      if (server is List && server.length == 10) {
        return server.map((e) => int.tryParse('$e') ?? 0).toList();
      }
      return List.filled(10, 0);
    }

    final values = currentMarks();

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NexoraSectionHeader(title: '${ws.classCode} · Class test'),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _subject.clamp(0, subjects.length - 1),
                  isExpanded: true,
                  items: List.generate(
                    subjects.length,
                    (i) => DropdownMenuItem(value: i, child: Text(subjects[i])),
                  ),
                  onChanged: (v) => setState(() => _subject = v ?? 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _unit,
                  items: [1, 2, 3, 4]
                      .map(
                        (u) =>
                            DropdownMenuItem(value: u, child: Text('Unit $u')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _unit = v ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (who == null)
            const Text(
              'No approved students in this class.',
              style: TextStyle(color: NexoraTokens.textMuted),
            )
          else ...[
            const Text(
              'Student',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: who['uid'].toString(),
              isExpanded: true,
              items: roster
                  .map(
                    (x) => DropdownMenuItem(
                      value: x['uid'].toString(),
                      child: Text('${x['name']} · ${x['uid']}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _learnerUid = v),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '10 questions',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${AcademicCatalog.total(values)} / 30',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 10,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.3,
              ),
              itemBuilder: (context, i) {
                final limit = AcademicCatalog.limits[i];
                return TextFormField(
                  key: ValueKey('$paperKey::${who['uid']}::$i'),
                  initialValue: '${values[i]}',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'Q${i + 1} / $limit'),
                  onChanged: (raw) {
                    final parsed = (int.tryParse(raw) ?? 0).clamp(0, limit);
                    final next = List<int>.from(values)..[i] = parsed;
                    setState(() {
                      _localGrades['$paperKey::${who['uid']}'] = next;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: ws.busy
                    ? null
                    : () => _confirmPublish(ws, who, sub, paperKey, values),
                child: const Text('Publish results'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmPublish(
    WorkspaceState ws,
    Map<String, dynamic> who,
    String sub,
    String paperKey,
    List<int> values,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publish results'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${who['name']} · $sub · Unit $_unit'),
              const SizedBox(height: 10),
              PaperBreakdown(marks: values),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final existingPaper = ws.scores[paperKey] is Map
                  ? Map<String, dynamic>.from(ws.scores[paperKey] as Map)
                  : <String, dynamic>{};
              existingPaper[who['uid'].toString()] = values;
              final nextScores = Map<String, dynamic>.from(ws.scores)
                ..[paperKey] = existingPaper;
              await ref
                  .read(workspaceProvider.notifier)
                  .saveKey(
                    'scores',
                    nextScores,
                    successMessage: 'Marks published',
                  );
            },
            child: const Text('Confirm publication'),
          ),
        ],
      ),
    );
  }
}
