import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/services/native_services.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class StudyMaterialsView extends ConsumerStatefulWidget {
  const StudyMaterialsView({super.key});

  @override
  ConsumerState<StudyMaterialsView> createState() => _StudyMaterialsViewState();
}

class _StudyMaterialsViewState extends ConsumerState<StudyMaterialsView> {
  int _subjectIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final subjects = ws.subjects;
    final sub = subjects[_subjectIndex.clamp(0, subjects.length - 1)];

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Subject', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            initialValue: _subjectIndex.clamp(0, subjects.length - 1),
            isExpanded: true,
            items: List.generate(
              subjects.length,
              (i) => DropdownMenuItem(value: i, child: Text(subjects[i])),
            ),
            onChanged: (v) => setState(() => _subjectIndex = v ?? 0),
          ),
          const SizedBox(height: 12),
          ...[1, 2, 3, 4].map((u) {
            final files = ws.notes.where((x) {
              if (x.length < 3) return false;
              final matchSub = x[0].toString() == sub;
              final matchUnit = x[1].toString().toLowerCase() == 'unit $u';
              final matchScope =
                  x.length < 4 || x[3] == null || x[3] == ws.classScopeKey;
              return matchSub && matchUnit && matchScope;
            }).toList();

            return Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: NexoraTokens.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unit $u',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  if (files.isEmpty)
                    Text(
                      'No notes published yet',
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    ...files.asMap().entries.map((e) {
                      final note = e.value;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subject notes ${e.key + 1}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextButton.icon(
                            onPressed: () => NativeServices.instance.shareText(
                              note.take(3).join('\n'),
                              subject: '$sub · Unit $u',
                            ),
                            icon: const Icon(LucideIcons.download, size: 16),
                            label: const Text('Share / Save'),
                          ),
                        ],
                      );
                    }),
                ],
              ),
            );
          }),
          if (ws.roleIndex == 1) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _openWriteNotes(ws, sub),
              child: const Text('Write notes'),
            ),
          ],
        ],
      ),
    );
  }

  void _openWriteNotes(WorkspaceState ws, String initialSub) {
    var sub = initialSub;
    var unit = 1;
    final ctrl = TextEditingController();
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Write notes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: sub,
                isExpanded: true,
                items: ws.subjects
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setModal(() => sub = v ?? sub),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: unit,
                items: [1, 2, 3, 4]
                    .map(
                      (u) => DropdownMenuItem(value: u, child: Text('Unit $u')),
                    )
                    .toList(),
                onChanged: (v) => setModal(() => unit = v ?? unit),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Content'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (ctrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await ref.read(workspaceProvider.notifier).saveKey(
                      'notes',
                      [
                        [sub, 'Unit $unit', ctrl.text.trim(), ws.classScopeKey],
                        ...ws.notes,
                      ],
                      successMessage: 'Notes published',
                    );
                  },
                  child: const Text('Publish notes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TestsView extends ConsumerStatefulWidget {
  const TestsView({super.key});

  @override
  ConsumerState<TestsView> createState() => _TestsViewState();
}

class _TestsViewState extends ConsumerState<TestsView> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final tests = ws.tests;
    final active = tests.isEmpty
        ? null
        : tests[_selectedIndex.clamp(0, tests.length - 1)];

    return Column(
      children: [
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (ws.roleIndex == 1) ...[
                ElevatedButton(
                  onPressed: () => _openCreateTest(ws),
                  child: const Text('Create test'),
                ),
                const SizedBox(height: 14),
              ],
              if (active == null)
                const Text(
                  'No tests scheduled for this semester.',
                  style: TextStyle(color: NexoraTokens.textMuted),
                )
              else ...[
                Text(
                  active['type'].toString(),
                  style: const TextStyle(
                    color: NexoraTokens.primaryBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  active['s'].toString(),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${active['when']} · ${active['at']} IST\n${active['room']}',
                ),
                const SizedBox(height: 6),
                Text(
                  active['info'].toString(),
                  style: const TextStyle(color: NexoraTokens.textMuted),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => NativeServices.instance.speakText(
                    [
                      active['type'],
                      active['s'],
                      active['when'],
                      active['at'],
                      active['room'],
                      active['info'],
                    ].join('. '),
                  ),
                  icon: const Icon(LucideIcons.volume2, size: 18),
                  label: const Text('Listen'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NexoraSectionHeader(title: 'Test timetable'),
              ...tests.asMap().entries.map((e) {
                final t = e.value;
                return NexoraRowTile(
                  title: t['s'].toString(),
                  subtitle: '${t['type']} · ${t['at']}',
                  leadingTime: t['when'].toString(),
                  icon: LucideIcons.graduationCap,
                  toneIndex: e.key,
                  onTap: () => setState(() => _selectedIndex = e.key),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  void _openCreateTest(WorkspaceState ws) {
    var type = 'Class test';
    var subject = ws.subjects.first;
    final whenCtrl = TextEditingController(text: WorkspaceState.dateOffset(4));
    final atCtrl = TextEditingController(text: '10:00');
    final roomCtrl = TextEditingController(text: 'Hall B');
    final infoCtrl = TextEditingController();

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
                  'Create test',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: const ['Class test', 'Normal test']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setModal(() => type = v ?? type),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: subject,
                  isExpanded: true,
                  items: ws.subjects
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setModal(() => subject = v ?? subject),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: whenCtrl,
                        decoration: const InputDecoration(labelText: 'Date'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: atCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Time (IST)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: 'Venue'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: infoCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Instructions'),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (infoCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx);
                      await ref.read(workspaceProvider.notifier).saveKey(
                        'tests',
                        [
                          {
                            'type': type,
                            's': subject,
                            'when': whenCtrl.text,
                            'at': atCtrl.text,
                            'room': roomCtrl.text,
                            'info': infoCtrl.text.trim(),
                            'scope': ws.classScopeKey,
                            'posted': WorkspaceState.todayIso(),
                          },
                          ...ws.tests,
                        ],
                        successMessage: 'Test and notice published',
                      );
                    },
                    child: const Text('Publish test and notify'),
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
