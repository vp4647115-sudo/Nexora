import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/nexora_theme.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

void showProfileSheet(
  BuildContext context,
  WidgetRef ref,
  WorkspaceState ws, {
  required VoidCallback onOpenSettings,
}) {
  final r = ws.roleIndex;
  final idLabel = const ['DEN ID', 'SIP ID', 'Admin ID'][r];
  final details = <(String, String)>[
    (idLabel, ws.den),
    if (r == 0) ...[
      ('Enrolment', ws.studentProfile['enrol']?.toString() ?? '2401001'),
      ('Branch', ws.branch),
      ('Academic year', ws.academicYear),
      ('Class', '${ws.classCode} · Year ${ws.yearOfStudy} · Sem ${ws.sem}'),
    ] else
      ('Department', r == 1 ? ws.branch : ws.scope),
    (
      'Email',
      ws.profile['email']?.toString() ??
          '${ws.firstName.toLowerCase()}@example.edu',
    ),
    ('Mobile', ws.profile['phone']?.toString() ?? 'Not added'),
  ];

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFECF3FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: const Color(0xFFDCE7FF),
                      child: Text(
                        ws.displayName
                            .split(' ')
                            .where((s) => s.isNotEmpty)
                            .take(2)
                            .map((s) => s[0])
                            .join(),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2649B8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ws.displayName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${ws.role} · ${ws.den}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...details.map(
                (d) => Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: NexoraTokens.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          d.$1,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          d.$2,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openEditProfile(context, ref, ws);
                      },
                      child: const Text('Edit profile'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickAndUploadPhoto(context, ref, ws);
                      },
                      child: const Text('Change photo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        onOpenSettings();
                      },
                      child: const Text('Settings'),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(workspaceProvider.notifier).logout();
                      },
                      child: const Text('Log out'),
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

void _openEditProfile(BuildContext context, WidgetRef ref, WorkspaceState ws) {
  final isStudent = ws.roleIndex == 0;
  final nameCtrl = TextEditingController(text: ws.displayName);
  final emailCtrl = TextEditingController(
    text:
        ws.profile['email']?.toString() ??
        '${ws.firstName.toLowerCase()}@example.edu',
  );
  final phoneCtrl = TextEditingController(
    text: ws.profile['phone']?.toString() ?? '',
  );

  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Edit profile'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isStudent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${ws.profile['email'] ?? ''} · Registered email',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          if (!isStudent) ...[
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Mobile'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(ctx);
            final key = 'profile${ws.role}';
            await ref.read(workspaceProvider.notifier).saveKey(key, {
              ...ws.profile,
              'name': nameCtrl.text.trim(),
              if (!isStudent) 'email': emailCtrl.text.trim(),
              'phone': phoneCtrl.text.trim(),
            }, successMessage: 'Profile updated');
          },
          child: const Text('Save profile'),
        ),
      ],
    ),
  );
}

Future<void> _pickAndUploadPhoto(
  BuildContext context,
  WidgetRef ref,
  WorkspaceState ws,
) async {
  final source = await showDialog<ImageSource>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Profile photo'),
      content: const Text('Choose image source'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, ImageSource.camera),
          child: const Text('Camera'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
          child: const Text('Gallery'),
        ),
      ],
    ),
  );
  if (source == null) return;
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: source,
    maxWidth: 600,
    maxHeight: 600,
    imageQuality: 85,
  );
  if (picked == null) return;
  try {
    final uploaded = await ref
        .read(workspaceRepoProvider)
        .uploadMedia(
          file: File(picked.path),
          name: 'profile.jpg',
          audience: 'private',
          contentType: 'image/jpeg',
        );
    await ref.read(workspaceProvider.notifier).saveKey('profile${ws.role}', {
      ...ws.profile,
      'photo': uploaded['url'],
    }, successMessage: 'Photo updated');
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

void showSettingsSheet(
  BuildContext context,
  WidgetRef ref,
  WorkspaceState ws, {
  required VoidCallback onOpenAcademicYears,
}) {
  final minCtrl = TextEditingController(text: '${ws.minimumAttendance}');

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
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
              Text('Settings', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (ws.isRoot) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: NexoraTokens.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: NexoraTokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cloud storage',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Supabase · ${ws.pendingCloud > 0 ? '${ws.pendingCloud} changes waiting' : 'No pending changes'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (ws.driveFolder != null)
                        TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(
                              'https://drive.google.com/drive/folders/${ws.driveFolder}',
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: const Text('Open media folder'),
                        ),
                      Row(
                        children: [
                          if (ws.driveReady)
                            OutlinedButton(
                              onPressed: () async {
                                final base = await ref
                                    .read(workspaceRepoProvider)
                                    .getBaseUrl();
                                await launchUrl(
                                  Uri.parse('$base/api/data?connect=1'),
                                  mode: LaunchMode.externalApplication,
                                );
                              },
                              child: Text(
                                ws.driveFolder != null
                                    ? 'Reconnect Drive'
                                    : 'Connect Google Drive',
                              ),
                            )
                          else
                            Expanded(
                              child: Text(
                                'Google Drive is waiting for OAuth credentials.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              ref.read(workspaceProvider.notifier).refresh();
                            },
                            child: const Text('Refresh status'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (ws.roleIndex == 0) ...[
                const Text(
                  'Academic details',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${ws.branch} · Semester ${ws.sem} · ${ws.classCode}\n${ws.academicYear}',
                ),
                Text(
                  'Contact your HOD to change your verified class.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onOpenAcademicYears();
                  },
                  child: const Text('Academic years'),
                ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show notification badge'),
                value: !ws.muteNotifications,
                onChanged: (v) {
                  Navigator.pop(ctx);
                  ref.read(workspaceProvider.notifier).saveKey(
                    'prefs${ws.role}',
                    {'mute': !v},
                  );
                },
              ),
              if (ws.roleIndex == 2) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Minimum attendance (%)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final val = int.tryParse(minCtrl.text) ?? 0;
                        if (val >= 1 && val <= 100) {
                          Navigator.pop(ctx);
                          ref
                              .read(workspaceProvider.notifier)
                              .saveKey('minimum', val);
                        }
                      },
                      child: const Text('Update'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openChangePasswordDialog(context, ref);
                      },
                      child: const Text('Change password'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(workspaceProvider.notifier).logout();
                      },
                      child: const Text('Log out'),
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

void _openChangePasswordDialog(BuildContext context, WidgetRef ref) {
  final cur = TextEditingController();
  final next = TextEditingController();
  final rep = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Change password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: cur,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Current password'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: next,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'New password',
              hintText: 'At least 12 characters',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: rep,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Confirm new password',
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
          onPressed: () async {
            if (next.text != rep.text || next.text.trim().length < 12) return;
            Navigator.pop(ctx);
            await ref
                .read(workspaceProvider.notifier)
                .changePassword(
                  currentPassword: cur.text,
                  nextPassword: next.text,
                );
          },
          child: const Text('Save password'),
        ),
      ],
    ),
  );
}

void showGlobalSearchSheet(
  BuildContext context,
  WorkspaceState ws,
  List<String> navItems,
  void Function(String page) onNavigate,
) {
  final items = <String>{
    ...navItems,
    'Settings',
    'Academic calendar',
    ...ws.subjects,
    ...ws.notices.map((n) => n[0].toString()),
  }.toList();

  var query = '';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final filtered = items
            .where((x) => x.toLowerCase().contains(query.trim().toLowerCase()))
            .toList();
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search pages, subjects and notices',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setModal(() => query = v),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final label = filtered[i];
                      return ListTile(
                        title: Text(label),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.pop(ctx);
                          if (navItems.contains(label) ||
                              label == 'Settings' ||
                              label == 'Academic calendar') {
                            onNavigate(label);
                          } else if (ws.subjects.contains(label)) {
                            onNavigate(
                              ws.roleIndex == 2
                                  ? 'Course Management'
                                  : ws.roleIndex == 1
                                  ? 'My Classes'
                                  : 'Timetable',
                            );
                          } else {
                            onNavigate(
                              ws.roleIndex == 1 ? 'Announcements' : 'Notices',
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
