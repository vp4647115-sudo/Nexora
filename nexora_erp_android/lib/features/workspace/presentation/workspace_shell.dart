import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../../core/widgets/nexora_logo.dart';
import '../../admin/presentation/admin_and_office_views.dart';
import '../../assignments/presentation/assignments_and_marks_view.dart';
import '../../attendance/presentation/attendance_view.dart';
import '../../dashboard/presentation/home_dashboard_view.dart';
import '../../fees/presentation/fees_view.dart';
import '../../notices/presentation/notices_view.dart';
import '../../profile/presentation/profile_and_settings_sheets.dart';
import '../../resources/presentation/resources_and_tests_view.dart';
import '../../timetable/presentation/timetable_view.dart';
import '../domain/workspace_state.dart';
import 'workspace_controller.dart';

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({super.key});

  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  String _page = 'Home';

  static const _menus = [
    [
      'Home',
      'My Profile',
      'Attendance',
      'Timetable',
      'Assignments',
      'Study Materials',
      'Test',
      'Results',
      'Fees',
      'Notices',
      'Feedback',
    ],
    [
      'Home',
      'My Classes',
      'Attendance',
      'Student Directory',
      'Assignments',
      'Study Materials',
      'Marks Management',
      'Timetable',
      'Analytics',
      'Test',
      'Announcements',
      'Course Management',
      'Fee Management',
      'Academic Years',
      'Feedback',
      'My Profile',
    ],
    [
      'Home',
      'Student Management',
      'Teacher Management',
      'Verification Requests',
      'Department Management',
      'Course Management',
      'Academic Years',
      'Fee Management',
      'Reports',
      'Notices',
      'Administrators',
      'My Profile',
    ],
  ];

  static IconData _iconFor(String page) {
    switch (page) {
      case 'Home':
        return LucideIcons.layoutDashboard;
      case 'My Profile':
        return LucideIcons.userRound;
      case 'Attendance':
        return LucideIcons.calendarCheck;
      case 'Timetable':
      case 'Academic Years':
        return LucideIcons.calendarDays;
      case 'Assignments':
        return LucideIcons.clipboardList;
      case 'Study Materials':
        return LucideIcons.bookOpen;
      case 'Test':
        return LucideIcons.graduationCap;
      case 'Results':
      case 'Analytics':
      case 'Reports':
        return LucideIcons.chartNoAxesCombined;
      case 'Fees':
      case 'Fee Management':
        return LucideIcons.wallet;
      case 'Notices':
      case 'Announcements':
        return LucideIcons.megaphone;
      case 'Feedback':
        return LucideIcons.messagesSquare;
      case 'My Classes':
        return LucideIcons.school;
      case 'Marks Management':
        return LucideIcons.notebookPen;
      case 'Verification Requests':
        return LucideIcons.shieldCheck;
      case 'Department Management':
        return LucideIcons.building2;
      case 'Course Management':
        return LucideIcons.libraryBig;
      case 'Settings':
        return LucideIcons.settings;
      case 'Help & support':
        return LucideIcons.circleQuestionMark;
      case 'Log out':
        return LucideIcons.logOut;
      default:
        return LucideIcons.users;
    }
  }

  void _navigate(String target, WorkspaceState ws) {
    if (target == 'Log out') {
      ref.read(workspaceProvider.notifier).logout();
      return;
    }
    if (target == 'My Profile') {
      showProfileSheet(
        context,
        ref,
        ws,
        onOpenSettings: () => _navigate('Settings', ws),
      );
      return;
    }
    if (target == 'Settings') {
      showSettingsSheet(
        context,
        ref,
        ws,
        onOpenAcademicYears: () => setState(() => _page = 'Academic Years'),
      );
      return;
    }
    if (target == 'Help & support') {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Help & support'),
          content: const Text(
            'Use More to browse modules. To change roles, log out and use the top-right menu on the login screen. For account support contact the academic office.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _page = target);
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    ref.listen<WorkspaceState>(workspaceProvider, (prev, next) {
      if (next.toastMessage != null &&
          next.toastMessage != prev?.toastMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.toastMessage!),
            backgroundColor: NexoraTokens.toastBackground,
          ),
        );
        ref.read(workspaceProvider.notifier).clearToast();
      }
    });

    final nav = _menus[ws.roleIndex];
    final initials = ws.displayName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0])
        .join();

    final bottomTargets = ws.roleIndex == 2
        ? ['Home', nav[1], nav[3], 'Reports']
        : ['Home', 'Timetable', 'Attendance', 'Assignments'];
    final bottomLabels = ws.roleIndex == 2
        ? const ['Home', 'Students', 'Approvals', 'Reports']
        : const ['Home', 'Schedule', 'Attendance', 'Work'];

    final activeBottomIndex = bottomTargets.indexOf(_page);

    return PopScope(
      canPop: _page == 'Home',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page != 'Home') {
          setState(() => _page = 'Home');
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: Text(
            _page,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Search',
              icon: const Icon(LucideIcons.search, size: 20),
              onPressed: () => showGlobalSearchSheet(
                context,
                ws,
                nav,
                (target) => _navigate(target, ws),
              ),
            ),
            Stack(
              children: [
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(LucideIcons.bell, size: 20),
                  onPressed: () => _navigate(
                    ws.roleIndex == 1 ? 'Announcements' : 'Notices',
                    ws,
                  ),
                ),
                if (!ws.muteNotifications)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 4),
              child: InkWell(
                onTap: () => _navigate('My Profile', ws),
                borderRadius: BorderRadius.circular(20),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: const Color(0xFFDCE7FF),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2649B8),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        drawer: Drawer(
          backgroundColor: Colors.white,
          child: SafeArea(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 14, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: NexoraLogo(size: 30, showWordmark: true),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    itemCount: nav.length,
                    itemBuilder: (_, i) {
                      final item = nav[i];
                      final selected = _page == item;
                      String? sectionLabel;
                      if (i == 0) {
                        sectionLabel = 'WORKSPACE';
                      } else if (i == 2) {
                        sectionLabel = ws.roleIndex == 2
                            ? 'MANAGEMENT'
                            : 'ACADEMICS';
                      } else if (i ==
                          (ws.roleIndex == 2
                              ? 8
                              : ws.roleIndex == 1
                              ? 9
                              : 8)) {
                        sectionLabel = ws.roleIndex == 2
                            ? 'OPERATIONS'
                            : 'CAMPUS';
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sectionLabel != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                              child: Text(
                                sectionLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                  color: NexoraTokens.textCaption,
                                ),
                              ),
                            ),
                          ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            selected: selected,
                            selectedTileColor: NexoraTokens.selectedSurface,
                            leading: Icon(
                              _iconFor(item),
                              size: 19,
                              color: selected
                                  ? NexoraTokens.primaryBlue
                                  : NexoraTokens.navInactive,
                            ),
                            title: Text(
                              item,
                              style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? NexoraTokens.primaryBlue
                                    : NexoraTokens.navInactive,
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              _navigate(item, ws);
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                for (final foot in const [
                  'Settings',
                  'Help & support',
                  'Log out',
                ])
                  ListTile(
                    dense: true,
                    leading: Icon(
                      _iconFor(foot),
                      size: 19,
                      color: NexoraTokens.navInactive,
                    ),
                    title: Text(foot),
                    onTap: () {
                      Navigator.pop(context);
                      _navigate(foot, ws);
                    },
                  ),
              ],
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: () => ref.read(workspaceProvider.notifier).refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
            child: Column(
              children: [
                if (ws.isOffline || ws.pendingSyncCount > 0)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: ws.isOffline
                          ? NexoraTokens.tintAmber
                          : NexoraTokens.tintBlue,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: ws.isOffline
                            ? NexoraTokens.toneAmber.withValues(alpha: 0.3)
                            : NexoraTokens.primaryBlue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          ws.isOffline
                              ? Icons.cloud_off_rounded
                              : Icons.sync_rounded,
                          size: 18,
                          color: ws.isOffline
                              ? NexoraTokens.toneAmber
                              : NexoraTokens.primaryBlue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            ws.isOffline
                                ? 'Offline mode · Showing cached data${ws.pendingSyncCount > 0 ? ' (${ws.pendingSyncCount} queued)' : ''}'
                                : '${ws.pendingSyncCount} offline change(s) pending sync',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (!ws.isOffline && ws.pendingSyncCount > 0)
                          TextButton(
                            onPressed: () => ref
                                .read(workspaceProvider.notifier)
                                .syncPendingQueue(),
                            child: const Text('Sync'),
                          ),
                      ],
                    ),
                  ),
                _buildPageContent(ws),
              ],
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          indicatorColor: NexoraTokens.selectedSurface,
          selectedIndex: activeBottomIndex >= 0 ? activeBottomIndex : 4,
          onDestinationSelected: (idx) {
            if (idx == 4) {
              _scaffoldKey.currentState?.openDrawer();
            } else {
              _navigate(bottomTargets[idx], ws);
            }
          },
          destinations: [
            for (var i = 0; i < 4; i++)
              NavigationDestination(
                icon: Icon(_iconFor(bottomTargets[i]), size: 20),
                label: bottomLabels[i],
              ),
            const NavigationDestination(
              icon: Icon(LucideIcons.ellipsis, size: 20),
              label: 'More',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageContent(WorkspaceState ws) {
    switch (_page) {
      case 'Home':
        return HomeDashboardView(
          ws: ws,
          onNavigate: (p) => _navigate(p, ws),
          onOpenAssignment: (t) => openAssignmentSheet(context, ref, ws, t),
        );
      case 'Attendance':
        return const AttendanceView();
      case 'Timetable':
        return TimetableView(ws: ws);
      case 'Academic calendar':
        return AcademicCalendarView(ws: ws);
      case 'Assignments':
        return const AssignmentsView();
      case 'Results':
        return const ResultsView();
      case 'Marks Management':
        return const MarksManagementView();
      case 'Study Materials':
        return const StudyMaterialsView();
      case 'Test':
        return const TestsView();
      case 'Fees':
      case 'Fee Management':
        return const FeesView();
      case 'Notices':
      case 'Announcements':
        return const NoticesView();
      case 'Verification Requests':
      case 'Teacher Management':
      case 'Administrators':
      case 'Student Management':
        return DirectoryView(page: _page);
      case 'Department Management':
        return const DepartmentsView();
      case 'Course Management':
        return CoursesView(ws: ws);
      case 'Academic Years':
        return const AcademicYearsView();
      case 'Feedback':
        return const FeedbackView();
      case 'Analytics':
      case 'Reports':
        return AnalyticsAndReportsView(ws: ws);
      case 'My Classes':
        return NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NexoraSectionHeader(title: 'My Classes · ${ws.classCode}'),
              ...ws.subjects.asMap().entries.map(
                (e) => NexoraRowTile(
                  title: e.value,
                  subtitle: '${ws.classCode} · ${ws.branch}',
                  icon: LucideIcons.school,
                  toneIndex: e.key,
                  onTap: () => _navigate('Attendance', ws),
                ),
              ),
            ],
          ),
        );
      case 'Student Directory':
        return NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NexoraSectionHeader(
                title: 'Student Directory · ${ws.roster.length}',
              ),
              if (ws.roster.isEmpty)
                const Text(
                  'No approved students in this class.',
                  style: TextStyle(color: NexoraTokens.textMuted),
                )
              else
                ...ws.roster.asMap().entries.map(
                  (e) => NexoraRowTile(
                    title: e.value['name'].toString(),
                    subtitle:
                        '${e.value['uid']} · ${e.value['branch'] ?? ws.branch}',
                    icon: LucideIcons.userRound,
                    toneIndex: e.key,
                    onTap: () {},
                  ),
                ),
            ],
          ),
        );
      default:
        return HomeDashboardView(
          ws: ws,
          onNavigate: (p) => _navigate(p, ws),
          onOpenAssignment: (t) => openAssignmentSheet(context, ref, ws, t),
        );
    }
  }
}
