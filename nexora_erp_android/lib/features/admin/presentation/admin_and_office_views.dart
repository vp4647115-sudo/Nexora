import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/academic_catalog.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../auth/presentation/credentials_card.dart';
import '../../dashboard/presentation/home_dashboard_view.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class DirectoryView extends ConsumerStatefulWidget {
  const DirectoryView({super.key, required this.page});

  final String page;

  @override
  ConsumerState<DirectoryView> createState() => _DirectoryViewState();
}

class _DirectoryViewState extends ConsumerState<DirectoryView> {
  String _query = '';
  String _statusFilter = 'Pending';
  final String _branchFilter = '';
  final int _yearFilter = 0;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final isReview = widget.page == 'Verification Requests';
    final isAdminRole = widget.page == 'Administrators';
    final isTeacherRole = widget.page == 'Teacher Management';
    final targetRole = isAdminRole
        ? 'Admin'
        : isTeacherRole
        ? 'Teacher'
        : 'Student';

    final list = ws.directory.where((x) {
      if (x['role'] != targetRole) {
        return false;
      }
      if (_branchFilter.isNotEmpty && x['branch'] != _branchFilter) {
        return false;
      }
      final yr = ((int.tryParse('${x['sem'] ?? 1}') ?? 1) / 2).ceil();
      if (_yearFilter != 0 && yr != _yearFilter) return false;
      final statusOk = isReview
          ? x['status'] == _statusFilter
          : x['status'] == 'Approved';
      if (!statusOk) return false;
      final hay = '${x['name']} ${x['uid']} ${x['email']} ${x['branch']}'
          .toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).toList();

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isReview ? 'Student verification' : '${targetRole}s',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (!isReview)
                ElevatedButton.icon(
                  onPressed: () => _openAddAccount(ws, targetRole),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text('Add ${targetRole.toLowerCase()}'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(ws.scope, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by name or ID',
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              if (isReview) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: 125,
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    items: const ['Pending', 'Approved', 'Rejected', 'Removed']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _statusFilter = v ?? 'Pending'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            const Text(
              'No matching records.',
              style: TextStyle(color: NexoraTokens.textMuted),
            )
          else
            ...list.map((x) {
              final uid = x['uid'].toString();
              final status = x['status'].toString();
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: NexoraTokens.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      x['name'].toString(),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${status == 'Pending' ? 'Enrolment ${x['enrol']}' : uid} · ${x['email']}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      x['scope']?.toString() ??
                          '${x['program']} · ${x['branch']} · Sem ${x['sem']} · Div ${x['div']} · ${x['year']}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    if (status == 'Pending')
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: ws.busy
                                ? null
                                : () => _confirmManage(
                                    'Approve and email credentials to ${x['email']}?',
                                    'review',
                                    {'id': uid, 'approve': true},
                                  ),
                            child: const Text('Approve'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: ws.busy
                                ? null
                                : () => _confirmManage(
                                    'Reject registration for ${x['email']}?',
                                    'review',
                                    {'id': uid, 'approve': false},
                                  ),
                            child: const Text('Reject'),
                          ),
                        ],
                      )
                    else if (!isReview &&
                        uid != ws.den &&
                        (!isAdminRole || ws.isRoot))
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: ws.busy
                                ? null
                                : () => _confirmManage(
                                    'Replace current password for ${x['name']}?',
                                    'reissue',
                                    {'id': uid},
                                  ),
                            child: const Text('Reset password'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: ws.busy
                                ? null
                                : () => _confirmManage(
                                    'Remove access for ${x['name']}? Records will be retained.',
                                    'disable',
                                    {'id': uid},
                                  ),
                            child: const Text('Remove access'),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _confirmManage(
    String prompt,
    String action,
    Map<String, dynamic> payload,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm action'),
        content: Text(prompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ref
        .read(workspaceProvider.notifier)
        .manageAction(action, payload);
    if (res != null && res['den'] != null && mounted) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Account issued'),
          content: CredentialsCard(receipt: res),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  void _openAddAccount(WorkspaceState ws, String targetRole) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final numCtrl = TextEditingController();
    final desigCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final qualCtrl = TextEditingController();
    final joinedCtrl = TextEditingController(text: WorkspaceState.todayIso());
    final officeCtrl = TextEditingController();

    final isFirst = ws.scope == AcademicCatalog.scopes[0];
    final isDegree = ws.scope.startsWith('Engineering');
    final scopeBranch = AcademicCatalog.branches.firstWhere(
      (b) => ws.scope.contains(b),
      orElse: () => AcademicCatalog.branches.first,
    );
    var branch = scopeBranch;
    var year = ws.years.first.first.toString();
    var sem = isFirst ? 1 : (isDegree ? 1 : 3);
    var div = 'A';
    var adminScope = ws.scope;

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
                  'Add ${targetRole.toLowerCase()}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: numCtrl,
                  decoration: InputDecoration(
                    labelText: targetRole == 'Teacher'
                        ? 'PTS / punching number'
                        : targetRole == 'Admin'
                        ? 'Admin number'
                        : 'Enrolment number',
                  ),
                ),
                const SizedBox(height: 10),
                if (targetRole == 'Admin') ...[
                  TextField(
                    controller: desigCtrl,
                    decoration: const InputDecoration(labelText: 'Designation'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Mobile number',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: qualCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Qualification',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: joinedCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Joining date',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: officeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Office location',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: adminScope,
                    isExpanded: true,
                    items: (ws.isRoot ? AcademicCatalog.scopes : [ws.scope])
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) =>
                        setModal(() => adminScope = v ?? adminScope),
                  ),
                ] else ...[
                  DropdownButtonFormField<String>(
                    initialValue: branch,
                    isExpanded: true,
                    items: (isFirst ? AcademicCatalog.branches : [scopeBranch])
                        .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                        .toList(),
                    onChanged: (v) => setModal(() => branch = v ?? branch),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: year,
                    items: ws.years
                        .map(
                          (y) => DropdownMenuItem(
                            value: y.first.toString(),
                            child: Text(y.first.toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModal(() => year = v ?? year),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: sem,
                          items:
                              (isFirst
                                      ? [1, 2]
                                      : isDegree
                                      ? [1, 2, 3, 4, 5, 6, 7, 8]
                                      : [3, 4, 5, 6])
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text('Sem $s'),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => setModal(() => sem = v ?? sem),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: div,
                          items: const ['A', 'B', 'C']
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d,
                                  child: Text('Div $d'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setModal(() => div = v ?? div),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final action = targetRole == 'Student'
                          ? 'addStudent'
                          : 'createStaff';
                      final res = await ref
                          .read(workspaceProvider.notifier)
                          .manageAction(action, {
                            'name': nameCtrl.text.trim(),
                            'email': emailCtrl.text.trim(),
                            'number': numCtrl.text.trim(),
                            'role': targetRole,
                            'program': isDegree ? 'Engineering' : 'Diploma',
                            'branch': branch,
                            'year': year,
                            'sem': '$sem',
                            'div': div,
                            'scope': adminScope,
                            'designation': desigCtrl.text.trim(),
                            'phone': phoneCtrl.text.trim(),
                            'qualification': qualCtrl.text.trim(),
                            'joined': joinedCtrl.text.trim(),
                            'office': officeCtrl.text.trim(),
                          });
                      if (res != null && res['den'] != null && mounted) {
                        showDialog<void>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Account issued'),
                            content: CredentialsCard(receipt: res),
                            actions: [
                              ElevatedButton(
                                onPressed: () => Navigator.pop(c),
                                child: const Text('Done'),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                    child: const Text('Create account'),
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

class DepartmentsView extends ConsumerWidget {
  const DepartmentsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(workspaceProvider);
    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Departments',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ElevatedButton(
                onPressed: () => _openAddDept(context, ref, ws),
                child: const Text('Add record'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...ws.departments.map((d) {
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                '${d[0]} · ${d[1]}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              children: [
                if (d.length <= 2)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text('Use Add record to complete setup.'),
                  )
                else
                  ...List.generate(d.length - 2, (i) {
                    const labels = [
                      'Programme',
                      'HOD',
                      'Email',
                      'Phone',
                      'Intake',
                      'Divisions',
                      'Office',
                    ];
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${labels[i]} · ${d[i + 2]}',
                          style: const TextStyle(color: NexoraTokens.textMuted),
                        ),
                      ),
                    );
                  }),
              ],
            );
          }),
        ],
      ),
    );
  }

  void _openAddDept(BuildContext context, WidgetRef ref, WorkspaceState ws) {
    final prog = ws.scope.split(' · ').first;
    var branch = AcademicCatalog.branches.first;
    final codeCtrl = TextEditingController();
    final seatsCtrl = TextEditingController(text: '60');
    final divCtrl = TextEditingController(text: 'A, B');
    final hodCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final officeCtrl = TextEditingController();
    var step = 1;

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
                  'Department setup · Step $step of 2',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (step == 1) ...[
                  DropdownButtonFormField<String>(
                    initialValue: branch,
                    items: AcademicCatalog.branches
                        .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                        .toList(),
                    onChanged: (v) => setModal(() => branch = v ?? branch),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Department code',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: seatsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Annual intake',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: divCtrl,
                    decoration: const InputDecoration(labelText: 'Divisions'),
                  ),
                ] else ...[
                  TextField(
                    controller: hodCtrl,
                    decoration: const InputDecoration(labelText: 'HOD name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Office email',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: officeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Office location',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (step == 1) {
                        setModal(() => step = 2);
                        return;
                      }
                      Navigator.pop(ctx);
                      final entry = [
                        branch,
                        codeCtrl.text.trim(),
                        prog,
                        hodCtrl.text.trim(),
                        emailCtrl.text.trim(),
                        phoneCtrl.text.trim(),
                        seatsCtrl.text.trim(),
                        divCtrl.text.trim(),
                        officeCtrl.text.trim(),
                      ];
                      final updated = [
                        entry,
                        ...ws.departments.where(
                          (x) =>
                              x[0] != branch || (x.length > 2 && x[2] != prog),
                        ),
                      ];
                      await ref
                          .read(workspaceProvider.notifier)
                          .saveKey('departments', updated);
                    },
                    child: Text(step == 1 ? 'Continue' : 'Save department'),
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

class CoursesView extends StatefulWidget {
  const CoursesView({super.key, required this.ws});
  final WorkspaceState ws;

  @override
  State<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends State<CoursesView> {
  String _branch = AcademicCatalog.branches.first;
  int _year = 1;

  @override
  Widget build(BuildContext context) {
    final dip = widget.ws.scope.startsWith('Diploma');
    final bi = AcademicCatalog.branches.indexOf(_branch).clamp(0, 2);
    final sems = [2 * _year - 1, 2 * _year];

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NexoraSectionHeader(
            title: dip ? 'Diploma · K Scheme' : 'Engineering',
          ),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  initialValue: _branch,
                  isExpanded: true,
                  items: AcademicCatalog.branches
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) => setState(() => _branch = v ?? _branch),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _year,
                  items: (dip ? [1, 2, 3] : [1, 2, 3, 4])
                      .map(
                        (y) =>
                            DropdownMenuItem(value: y, child: Text('Year $y')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _year = v ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...sems.map((n) {
            final subs =
                (dip ? AcademicCatalog.core : AcademicCatalog.degree)[bi][n - 1]
                    .split('|');
            final elec =
                (dip && n >= 5 && n - 5 < AcademicCatalog.electives[bi].length)
                ? AcademicCatalog.electives[bi][n - 5].split('|')
                : const <String>[];
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                'Semester $n',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              children: [
                ...subs.map(
                  (s) => Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(s),
                    ),
                  ),
                ),
                if (elec.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Electives · Choose one',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  ...elec.map(
                    (e) => Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(e),
                      ),
                    ),
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class AcademicYearsView extends ConsumerStatefulWidget {
  const AcademicYearsView({super.key});

  @override
  ConsumerState<AcademicYearsView> createState() => _AcademicYearsViewState();
}

class _AcademicYearsViewState extends ConsumerState<AcademicYearsView> {
  String _selectedYear = '';

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    if (_selectedYear.isNotEmpty) {
      final list = ws.roster.where((p) => p['year'] == _selectedYear).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: () => setState(() => _selectedYear = ''),
            child: const Text('← Academic years'),
          ),
          AttendanceByYearCard(ws: ws, yearFilter: _selectedYear),
          const SizedBox(height: 14),
          NexoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NexoraSectionHeader(title: 'Student records · ${list.length}'),
                if (list.isEmpty)
                  const Text(
                    'No student records for this year.',
                    style: TextStyle(color: NexoraTokens.textMuted),
                  )
                else
                  ...list.map(
                    (p) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${p['name']} · ${p['uid']}'),
                      subtitle: Text(
                        '${p['branch']} · Semester ${p['sem']} · ${p['div']}',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElevatedButton(
            onPressed: () => _openCreateYear(ws),
            child: const Text('Add academic year'),
          ),
          const SizedBox(height: 12),
          ...ws.years.map((y) {
            final title = y[0].toString();
            final sub = y.length > 2 ? '${y[2]} – ${y[3]}' : y[1].toString();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(sub),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() => _selectedYear = title),
            );
          }),
        ],
      ),
    );
  }

  void _openCreateYear(WorkspaceState ws) {
    final startCtrl = TextEditingController(text: '2027-06-01');
    final endCtrl = TextEditingController(text: '2028-05-31');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create academic year'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: startCtrl,
              decoration: const InputDecoration(
                labelText: 'Start date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: endCtrl,
              decoration: const InputDecoration(
                labelText: 'End date (YYYY-MM-DD)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(workspaceProvider.notifier).manageAction('years', {
                'start': startCtrl.text.trim(),
                'end': endCtrl.text.trim(),
              });
            },
            child: const Text('Create year'),
          ),
        ],
      ),
    );
  }
}

class FeedbackView extends ConsumerStatefulWidget {
  const FeedbackView({super.key});

  @override
  ConsumerState<FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends ConsumerState<FeedbackView> {
  String? _to;
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final targets = ws.targets;
    final selected =
        _to ?? (targets.isNotEmpty ? targets.first[0].toString() : null);

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NexoraSectionHeader(
            title:
                'Feedback for ${ws.role == 'Teacher' ? 'a student' : 'a teacher'}',
          ),
          if (targets.isEmpty)
            const Text(
              'No assigned recipients yet.',
              style: TextStyle(color: NexoraTokens.textMuted),
            )
          else ...[
            DropdownButtonFormField<String>(
              initialValue: selected,
              isExpanded: true,
              items: targets
                  .map(
                    (t) => DropdownMenuItem(
                      value: t[0].toString(),
                      child: Text('${t[1]} · ${t[0]}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _to = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 4,
              maxLength: 600,
              decoration: const InputDecoration(labelText: 'Feedback'),
            ),
            Text(
              'Your HOD can see your latest submission for this recipient.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: ws.busy
                  ? null
                  : () async {
                      if (selected == null || _ctrl.text.trim().isEmpty) return;
                      final res = await ref
                          .read(workspaceProvider.notifier)
                          .manageAction('feedback', {
                            'to': selected,
                            'text': _ctrl.text.trim(),
                          });
                      if (res != null) _ctrl.clear();
                    },
              child: const Text('Submit feedback'),
            ),
          ],
        ],
      ),
    );
  }
}

class AnalyticsAndReportsView extends StatelessWidget {
  const AnalyticsAndReportsView({super.key, required this.ws});
  final WorkspaceState ws;

  @override
  Widget build(BuildContext context) {
    if (ws.roleIndex == 2) {
      return AttendanceByYearCard(ws: ws);
    }
    const months = ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const values = [71.0, 77.0, 83.0, 78.0, 86.0];
    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NexoraSectionHeader(
            title: 'Academic performance',
            icon: LucideIcons.chartNoAxesCombined,
          ),
          const Text(
            'Class average by month',
            style: TextStyle(color: NexoraTokens.textMuted),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (i) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${values[i].toInt()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: values[i] * 1.35,
                          decoration: const BoxDecoration(
                            color: Color(0xFF527AF0),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          months[i],
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
