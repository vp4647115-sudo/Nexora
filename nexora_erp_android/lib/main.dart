import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/services/native_services.dart';
import 'core/theme/nexora_theme.dart';
import 'features/auth/presentation/force_password_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/workspace/presentation/workspace_controller.dart';
import 'features/workspace/presentation/workspace_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NativeServices.instance.initNotifications();
  runApp(const ProviderScope(child: NexoraErpApp()));
}

final _routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const _RootGate()),
    ],
  );
});

class NexoraErpApp extends ConsumerWidget {
  const NexoraErpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    return MaterialApp.router(
      title: 'NEXORA ERP',
      debugShowCheckedModeBanner: false,
      theme: buildNexoraTheme(),
      routerConfig: router,
    );
  }
}

class _RootGate extends ConsumerWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(workspaceProvider);
    if (ws.loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: NexoraTokens.primaryBlue),
              SizedBox(height: 14),
              Text('Loading NEXORA workspace…'),
            ],
          ),
        ),
      );
    }
    if (ws.mustChange) return const ForcePasswordScreen();
    if (ws.signedOut) return const LoginScreen();
    return const WorkspaceShell();
  }
}
