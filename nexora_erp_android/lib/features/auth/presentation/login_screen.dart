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
              Text('Sign in as', style: Theme.of(context).textTheme.titleLarge),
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
    final headingText = const [
      'Welcome back',
      'Teacher portal',
      'Admin portal',
    ][r];
    final descText = const [
      'Sign in with your DEN ID to view classes, attendance and results.',
      'Sign in with your SIP ID to manage classes, attendance and marks.',
      'Sign in with your Admin ID to manage institution operations.',
    ][r];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final isCompact = screenHeight < 700;
            final isTall = screenHeight > 860;
            final photoHeight = isCompact
                ? 200.0
                : isTall
                ? 268.0
                : (screenHeight * 0.28).clamp(220.0, 260.0);
            final topPadding = isCompact ? 16.0 : 20.0;
            final sectionGap = isCompact
                ? 20.0
                : isTall
                ? 28.0
                : 24.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                topPadding,
                24,
                isCompact ? 24 : 32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. NEXORA logo and hamburger menu
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const NexoraLogo(size: 32),
                                const SizedBox(width: 10),
                                Text(
                                  'NEXORA',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                        color: NexoraTokens.textHeading,
                                      ),
                                ),
                              ],
                            ),
                            Material(
                              color: NexoraTokens.background,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: _openRolePicker,
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    LucideIcons.menu,
                                    size: 22,
                                    color: NexoraTokens.textHeading,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sectionGap),

                        // 2. Real-world campus photograph
                        Container(
                          width: double.infinity,
                          height: photoHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: NexoraTokens.border.withValues(alpha: 0.7),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: NexoraTokens.textHeading.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.asset(
                              'assets/images/campus_photo.jpg',
                              width: double.infinity,
                              height: photoHeight,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        SizedBox(height: sectionGap),

                        // 3. Welcome heading & 4. Login description
                        Text(
                          headingText,
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: NexoraTokens.textHeading,
                                letterSpacing: -0.7,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          descText,
                          style: const TextStyle(
                            color: NexoraTokens.textMuted,
                            fontSize: 15,
                            height: 1.45,
                          ),
                        ),
                        if (ws.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: NexoraTokens.tintRed,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: NexoraTokens.toneRed.withValues(
                                  alpha: 0.28,
                                ),
                              ),
                            ),
                            child: Text(
                              ws.errorMessage!,
                              style: const TextStyle(
                                color: NexoraTokens.errorText,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: sectionGap),

                        // 5. DEN ID / Role ID field
                        Text(
                          idLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: NexoraTokens.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _idCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: idHint,
                            prefixIcon: const Icon(
                              LucideIcons.userRound,
                              size: 19,
                              color: NexoraTokens.textMuted,
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        const SizedBox(height: 18),

                        // 6. Password field
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: NexoraTokens.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: !_showPassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
                            prefixIcon: const Icon(
                              LucideIcons.lockKeyhole,
                              size: 19,
                              color: NexoraTokens.textMuted,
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
                                color: NexoraTokens.textMuted,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),

                        // 7. Remember me & Forgot Password
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () =>
                                    setState(() => _remember = !_remember),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: Checkbox(
                                          value: _remember,
                                          onChanged: (v) => setState(
                                            () => _remember = v ?? false,
                                          ),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Remember me',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: NexoraTokens.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () {
                                  ref
                                      .read(workspaceProvider.notifier)
                                      .clearError();
                                  _openRecovery();
                                },
                                child: const Text(
                                  'Forgot password?',
                                  style: TextStyle(
                                    color: NexoraTokens.tonePurple,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 8. Register and Login buttons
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
                                    ws.busy ? 'Signing in…' : 'Log in',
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
                              child: Text(ws.busy ? 'Signing in…' : 'Log in'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
