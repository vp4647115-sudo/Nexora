import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_erp/core/theme/nexora_theme.dart';
import 'package:nexora_erp/features/assignments/presentation/assignments_and_marks_view.dart';
import 'package:nexora_erp/features/auth/presentation/credentials_card.dart';
import 'package:nexora_erp/features/auth/presentation/login_screen.dart';
import 'package:nexora_erp/features/workspace/domain/workspace_state.dart';
import 'package:nexora_erp/features/workspace/presentation/workspace_controller.dart';

class _FakeWorkspaceController extends WorkspaceController {
  _FakeWorkspaceController(super.repo);

  @override
  Future<void> refresh() async {
    state = const WorkspaceState(loading: false, signedOut: true);
  }
}

void main() {
  testWidgets('LoginScreen renders Student login with Register and Log in', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workspaceProvider.overrideWith(
            (ref) => _FakeWorkspaceController(ref.watch(workspaceRepoProvider)),
          ),
        ],
        child: MaterialApp(
          theme: buildNexoraTheme(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('DEN ID'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('CredentialsCard displays DEN ID and temporary password', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNexoraTheme(),
        home: const Scaffold(
          body: CredentialsCard(
            receipt: {
              'den': 'DEN2401001',
              'sent': false,
              'temporary': 'tempPass123456',
            },
          ),
        ),
      ),
    );

    expect(find.text('DEN ID'), findsOneWidget);
    expect(find.text('DEN2401001'), findsOneWidget);
    expect(find.text('tempPass123456'), findsOneWidget);
  });

  testWidgets('PaperBreakdown renders 10 questions and total', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNexoraTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: PaperBreakdown(marks: [2, 2, 4, 2, 4, 2, 4, 2, 4, 4]),
          ),
        ),
      ),
    );

    expect(find.text('10 questions · 30 marks'), findsOneWidget);
    expect(find.text('30 / 30'), findsOneWidget);
  });
}
