import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_erp/core/errors/error_mapper.dart';
import 'package:nexora_erp/core/theme/nexora_theme.dart';
import 'package:nexora_erp/features/auth/presentation/login_screen.dart';
import 'package:nexora_erp/features/workspace/domain/workspace_state.dart';
import 'package:nexora_erp/features/workspace/presentation/workspace_controller.dart';
import 'package:nexora_erp/features/workspace/presentation/workspace_shell.dart';

class _StubWorkspaceController extends WorkspaceController {
  _StubWorkspaceController(super.repo, WorkspaceState initial) {
    state = initial;
  }

  @override
  Future<void> refresh() async {}

  @override
  Future<void> syncPendingQueue() async {}
}

const _forbiddenPatterns = <String>[
  'http://',
  'https://',
  'localhost',
  '127.0.0.1',
  '/api/',
  'bearer ',
  'eyj',
  'supabase',
  'api_key',
  'client_secret',
  'service_role',
  'database_url',
  'otp_hmac_secret',
  'redis_password',
  'stacktrace',
  'dioexception',
  'socketexception',
  'oauth credentials',
];

void _assertNoTechnicalLeakage(WidgetTester tester, String screenLabel) {
  final textWidgets = tester.widgetList<Text>(find.byType(Text));
  for (final widget in textWidgets) {
    final content = (widget.data ?? widget.textSpan?.toPlainText() ?? '')
        .toLowerCase();
    for (final pattern in _forbiddenPatterns) {
      expect(
        content.contains(pattern),
        isFalse,
        reason:
            'Forbidden technical string "$pattern" found on $screenLabel: "$content"',
      );
    }
  }
}

WorkspaceState _syntheticWorkspace(String role) {
  return WorkspaceState(
    loading: false,
    signedOut: false,
    raw: {
      'role': role,
      'den': role == 'Student'
          ? 'DEN-2401001'
          : role == 'Teacher'
              ? 'SIP-101'
              : 'ADM-001',
      'scope': '2026–27 · Sem 2 · Div A',
      'driveReady': true,
      'pendingCloud': 0,
      'profile$role': {
        'name': 'Test $role',
        'email': '${role.toLowerCase()}@example.edu',
        'phone': '9876543210',
        'branch': 'Computer Engineering',
        'year': '2026–27',
        'div': 'A',
      },
      'years': [
        ['2026–27', 'Active'],
      ],
      'roster': [
        {
          'uid': 'u1',
          'name': 'Aarav Sharma',
          'den': 'DEN-2401001',
          'enrol': '2401001',
          'roll': '01',
          'branch': 'Computer Engineering',
          'year': '2026–27',
          'div': 'A',
        },
      ],
      'teachers': [
        {
          'uid': 't1',
          'name': 'Prof. Mehta',
          'sip': 'SIP-101',
          'branch': 'Computer Engineering',
        },
      ],
      'notices': [
        ['Orientation Schedule', 'Classes begin Monday at 9 AM.', '2026-12-23'],
      ],
      'broadcast': [
        ['Campus Notice', 'Library open till 7 PM.', '2026-12-23'],
      ],
    },
  );
}

void main() {
  group('SEC-003 & SEC-008: NexoraErrorMapper security guarantees', () {
    test('maps HTTP status codes to friendly messages', () {
      expect(
        NexoraErrorMapper.fromStatusCode(500),
        'Something went wrong. Please try again.',
      );
      expect(NexoraErrorMapper.fromStatusCode(401), 'Please sign in again.');
      expect(
        NexoraErrorMapper.fromStatusCode(401, serverMessage: 'Invalid password'),
        'Incorrect ID or password.',
      );
      expect(
        NexoraErrorMapper.fromStatusCode(403),
        'You do not have permission to access this feature.',
      );
      expect(
        NexoraErrorMapper.fromStatusCode(404),
        'The requested information is unavailable.',
      );
      expect(
        NexoraErrorMapper.fromStatusCode(429),
        'Too many attempts. Please try again later.',
      );
    });

    test('strips internal URLs, SQL errors, and stack traces', () {
      expect(
        NexoraErrorMapper.toUserMessage(
          Exception('DioException: https://internal.supabase.co/api/data failed'),
        ),
        'Something went wrong. Please try again.',
      );
      expect(
        NexoraErrorMapper.toUserMessage(
          Exception('Postgres SQLSTATE 42P01 relation users does not exist'),
        ),
        'Unable to load information right now.',
      );
      expect(
        NexoraErrorMapper.toUserMessage(
          const SocketException('Failed host lookup'),
        ),
        'Please check your internet connection.',
      );
      expect(
        NexoraErrorMapper.toUserMessage(TimeoutException('timed out')),
        'The connection is taking longer than expected.',
      );
      expect(
        NexoraErrorMapper.fromDioException(
          DioException(
            requestOptions: RequestOptions(path: '/api/data'),
            type: DioExceptionType.connectionTimeout,
          ),
        ),
        'The connection is taking longer than expected.',
      );
    });
  });

  group('SEC-001, SEC-002, SEC-024: UI Information Exposure Audit', () {
    testWidgets('LoginScreen has no technical UI leaks or server config', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceProvider.overrideWith(
              (ref) => _StubWorkspaceController(
                ref.watch(workspaceRepoProvider),
                const WorkspaceState(loading: false, signedOut: true),
              ),
            ),
          ],
          child: MaterialApp(
            theme: buildNexoraTheme(),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Server endpoint'), findsNothing);
      expect(find.text('NEXORA API Server'), findsNothing);
      _assertNoTechnicalLeakage(tester, 'LoginScreen');
    });

    for (final role in ['Student', 'Teacher', 'Admin']) {
      testWidgets('$role dashboard exposes zero internal technical strings', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workspaceProvider.overrideWith(
                (ref) => _StubWorkspaceController(
                  ref.watch(workspaceRepoProvider),
                  _syntheticWorkspace(role),
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildNexoraTheme(),
              home: const WorkspaceShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        _assertNoTechnicalLeakage(tester, '$role Dashboard');
      });
    }
  });
}
