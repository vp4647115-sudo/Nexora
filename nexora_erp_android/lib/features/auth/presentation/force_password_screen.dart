import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../../core/widgets/nexora_logo.dart';
import '../../workspace/presentation/workspace_controller.dart';

class ForcePasswordScreen extends ConsumerStatefulWidget {
  const ForcePasswordScreen({super.key});

  @override
  ConsumerState<ForcePasswordScreen> createState() =>
      _ForcePasswordScreenState();
}

class _ForcePasswordScreenState extends ConsumerState<ForcePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _nextCtrl = TextEditingController();
  final _repeatCtrl = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _nextCtrl.dispose();
    _repeatCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _localError = null);
    if (!_formKey.currentState!.validate()) return;
    if (_nextCtrl.text != _repeatCtrl.text) {
      setState(() => _localError = 'The new passwords do not match.');
      return;
    }
    await ref
        .read(workspaceProvider.notifier)
        .changePassword(
          currentPassword: _currentCtrl.text,
          nextPassword: _nextCtrl.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final err = _localError ?? ws.errorMessage;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE7F1FF), Color(0xFFF8FBFF)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: NexoraCard(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NexoraLogo(size: 36),
                        const SizedBox(height: 18),
                        Text(
                          'Set your password',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Account ID · ${ws.den}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Temporary password',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _currentCtrl,
                          obscureText: true,
                          validator: (v) =>
                              (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'New password',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nextCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            hintText: 'At least 12 characters',
                          ),
                          validator: (v) {
                            if (v == null || v.trim().length < 12) {
                              return 'Use 12–128 characters';
                            }
                            if (v.length > 128) return 'Max 128 characters';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Confirm new password',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _repeatCtrl,
                          obscureText: true,
                          validator: (v) =>
                              (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                        if (err != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            err,
                            style: const TextStyle(
                              color: NexoraTokens.errorText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: ws.busy ? null : _submit,
                            child: Text(ws.busy ? 'Saving…' : 'Save password'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              ref.read(workspaceProvider.notifier).logout(),
                          child: const Text('Return to login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
