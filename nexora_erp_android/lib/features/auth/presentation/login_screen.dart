import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../../core/widgets/nexora_logo.dart';
import '../../workspace/presentation/workspace_controller.dart';
import 'credentials_card.dart';
import 'onboard_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String _role = 'Student';
  bool _remember = false;
  bool _showPassword = false;

  static const _roles = ['Student', 'Teacher', 'Admin'];

  @override
  void initState() {
    super.initState();
    _loadLastDen();
  }

  Future<void> _loadLastDen() async {
    final last = await ref.read(workspaceRepoProvider).getLastDenId();
    if (mounted && last != null && last.isNotEmpty && _role == 'Student') {
      _idCtrl.text = last;
    }
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(workspaceProvider.notifier)
        .login(
          role: _role,
          id: _idCtrl.text,
          password: _passCtrl.text,
          remember: _remember,
        );
  }

  void _openRolePicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) {
        const descriptions = [
          'Academics and fees',
          'Teaching and assessment',
          'Institution management',
        ];
        const roleIcons = [
          LucideIcons.graduationCap,
          LucideIcons.bookOpen,
          LucideIcons.building2,
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Login options',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: 'Server endpoint',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openServerConfig();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...List.generate(_roles.length, (i) {
                final r = _roles[i];
                return NexoraRowTile(
                  title: '$r login',
                  subtitle: descriptions[i],
                  icon: roleIcons[i],
                  toneIndex: i,
                  badge: r == _role ? 'Selected' : null,
                  onTap: () {
                    setState(() {
                      _role = r;
                      if (_role != 'Student') _idCtrl.clear();
                    });
                    ref.read(workspaceProvider.notifier).clearError();
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openServerConfig() async {
    final repo = ref.read(workspaceRepoProvider);
    final current = await repo.getBaseUrl();
    if (!mounted) return;
    final ctrl = TextEditingController(text: current);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('NEXORA API Server'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Backend Base URL',
            hintText:
                'https://nexora-college-workspace.paperybun64.chatgpt.site',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await repo.setBaseUrl(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              await ref.read(workspaceProvider.notifier).refresh();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openRecovery() {
    if (_role != 'Student') {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Password recovery'),
          content: const Text(
            'Contact the college administrator for staff account recovery.',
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

    final enrolCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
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
        child: Consumer(
          builder: (context, ref, _) {
            final ws = ref.watch(workspaceProvider);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Password recovery',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter the enrolment number and email you used during registration. Only approved students can recover access.',
                  style: TextStyle(color: NexoraTokens.textMuted, height: 1.45),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: enrolCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Enrolment number',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                if (ws.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    ws.errorMessage!,
                    style: const TextStyle(color: NexoraTokens.errorText),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: ws.busy
                        ? null
                        : () async {
                            final receipt = await ref
                                .read(workspaceProvider.notifier)
                                .recoverPassword(
                                  enrol: enrolCtrl.text,
                                  email: emailCtrl.text,
                                );
                            if (receipt != null && ctx.mounted) {
                              Navigator.pop(ctx);
                              _idCtrl.text = receipt['den']?.toString() ?? '';
                              _showCredentialsDialog(receipt);
                            }
                          },
                    child: Text(
                      ws.busy ? 'Checking…' : 'Request temporary password',
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showCredentialsDialog(Map<String, dynamic> receipt) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Student access'),
        content: CredentialsCard(receipt: receipt),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Return to login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final r = _roles.indexOf(_role);
    final idLabel = const ['DEN ID', 'Teacher ID (SIP)', 'Admin ID'][r];
    final idHint = const [
      'Enter your DEN ID',
      'SIP + punching number',
      'Enter your admin ID',
    ][r];

    return Scaffold(
      backgroundColor: _role == 'Student'
          ? const Color(0xFFF3F7FF)
          : Colors.white,
      body: Column(
        children: [
          CampusHeaderArtwork(
            height: MediaQuery.sizeOf(context).height < 700 ? 155 : 205,
            onMenuTap: _openRolePicker,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    padding: _role == 'Student'
                        ? const EdgeInsets.all(20)
                        : const EdgeInsets.symmetric(horizontal: 6),
                    decoration: _role == 'Student'
                        ? BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE1E9F6)),
                          )
                        : null,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_role login',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          if (_role == 'Student') ...[
                            const SizedBox(height: 6),
                            const Text(
                              'View classes, attendance and results.',
                              style: TextStyle(
                                color: NexoraTokens.textMuted,
                                fontSize: 15,
                              ),
                            ),
                          ],
                          if (ws.errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              ws.errorMessage!,
                              style: const TextStyle(
                                color: NexoraTokens.errorText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            idLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _idCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              hintText: idHint,
                              prefixIcon: const Icon(
                                LucideIcons.userRound,
                                size: 19,
                                color: Color(0xFF627590),
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Password',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passCtrl,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: _role == 'Student'
                                  ? 'Your password'
                                  : 'Enter your password',
                              prefixIcon: const Icon(
                                LucideIcons.lockKeyhole,
                                size: 19,
                                color: Color(0xFF627590),
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                                icon: Icon(
                                  _showPassword
                                      ? LucideIcons.eyeOff
                                      : LucideIcons.eye,
                                  size: 19,
                                ),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              InkWell(
                                onTap: () =>
                                    setState(() => _remember = !_remember),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Checkbox(
                                      value: _remember,
                                      onChanged: (v) => setState(
                                        () => _remember = v ?? false,
                                      ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    const Text('Remember me'),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(workspaceProvider.notifier)
                                      .clearError();
                                  _openRecovery();
                                },
                                child: const Text(
                                  'Forgot password?',
                                  style: TextStyle(
                                    color: NexoraTokens.primaryBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (_role == 'Student')
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      final years = ws.years
                                          .map((y) => y.first.toString())
                                          .toList();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              OnboardScreen(years: years),
                                        ),
                                      );
                                    },
                                    child: const Text('Register'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: ws.busy ? null : _submit,
                                    child: Text(
                                      ws.busy ? 'Opening…' : 'Log in',
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: ws.busy ? null : _submit,
                                child: Text(ws.busy ? 'Opening…' : 'Log in'),
                              ),
                            ),
                          if (_role == 'Student') ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2F7FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFDBE7FB),
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    LucideIcons.circleQuestionMark,
                                    size: 20,
                                    color: NexoraTokens.primaryBlue,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Need help signing in?',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        SizedBox(height: 3),
                                        Text(
                                          'For password recovery, use your enrolment number and registered email.',
                                          style: TextStyle(
                                            color: NexoraTokens.textMuted,
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
