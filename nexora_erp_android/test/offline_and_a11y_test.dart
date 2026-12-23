import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nexora_erp/core/network/nexora_api_client.dart';
import 'package:nexora_erp/core/storage/offline_database.dart';
import 'package:nexora_erp/core/storage/secure_session_storage.dart';
import 'package:nexora_erp/core/theme/nexora_theme.dart';
import 'package:nexora_erp/features/admin/presentation/admin_and_office_views.dart';
import 'package:nexora_erp/features/dashboard/presentation/home_dashboard_view.dart';
import 'package:nexora_erp/features/timetable/presentation/timetable_view.dart';
import 'package:nexora_erp/features/workspace/data/workspace_repository.dart';
import 'package:nexora_erp/features/workspace/domain/workspace_state.dart';

class _MockApi extends Mock implements NexoraApiClient {}

class _MockDb extends Mock implements OfflineDatabase {}

class _MockStorage extends Mock implements SecureSessionStorage {}

void main() {
  group('Offline Synchronization & Security Rules', () {
    test(
      'rejects offline queueing for privileged/payment operations',
      () async {
        final repo = WorkspaceRepository(
          api: _MockApi(),
          db: _MockDb(),
          storage: _MockStorage(),
        );

        for (final restricted in [
          'payments',
          'review',
          'createStaff',
          'plans',
        ]) {
          await expectLater(
            () => repo.enqueueOfflineSave(restricted, {'x': 1}),
            throwsA(isA<NexoraApiException>()),
          );
        }
      },
    );

    test(
      'queues offline-eligible draft attendance and flushes in order',
      () async {
        final api = _MockApi();
        final db = _MockDb();
        final repo = WorkspaceRepository(
          api: api,
          db: db,
          storage: _MockStorage(),
        );

        when(() => db.enqueueOperation('draft', any()))
            .thenAnswer((_) async {});
        await repo.enqueueOfflineSave('draft', {
          'OS::2026-12-22': {'DEN1': 'Present'},
        });
        verify(() => db.enqueueOperation('draft', any())).called(1);

        when(() => db.getPendingOperations()).thenAnswer(
          (_) async => [
            const QueuedOperation(
              id: 1,
              opKey: 'draft',
              payload: {
                'OS::2026-12-22': {'DEN1': 'Present'},
              },
              createdAt: 1000,
              retries: 0,
            ),
          ],
        );
        when(() => api.postAction('draft', any()))
            .thenAnswer((_) async => true);
        when(() => db.removeOperation(1)).thenAnswer((_) async {});

        final synced = await repo.flushSyncQueue();
        expect(synced, 1);
        verify(() => db.removeOperation(1)).called(1);
      },
    );

    test('rejects files over 25 MB before upload', () async {
      final api = NexoraApiClient(storage: _MockStorage());
      final tempDir = Directory.systemTemp;
      final bigFile = File('${tempDir.path}/nexora_test_26mb.bin');
      final raf = bigFile.openSync(mode: FileMode.write);
      raf.truncateSync(26 * 1024 * 1024);
      raf.closeSync();

      try {
        await expectLater(
          () => api.uploadMedia(
            file: bigFile,
            name: 'big.pdf',
            audience: 'private',
            contentType: 'application/pdf',
          ),
          throwsA(isA<NexoraApiException>()),
        );
      } finally {
        if (bigFile.existsSync()) bigFile.deleteSync();
      }
    });
  });

  group('Role Dashboards & Responsiveness (Small Phone 360x640)', () {
    testWidgets(
      'Student, Teacher, and Admin dashboards render cleanly on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        for (final role in ['Student', 'Teacher', 'Admin']) {
          final ws = WorkspaceState(
            loading: false,
            signedOut: false,
            raw: {
              'role': role,
              'den': role == 'Admin'
                  ? 'ADM01'
                  : role == 'Teacher'
                  ? 'SIP1042'
                  : 'DEN2401001',
              'scope': 'Diploma · Computer Engineering · Years 2–3',
              'profile$role': {
                'name': 'Test User',
                'branch': 'Computer Engineering',
                'sem': '5',
              },
            },
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: buildNexoraTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: HomeDashboardView(
                    ws: ws,
                    onNavigate: (_) {},
                    onOpenAssignment: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(find.text('Hello, Test'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'TimetableView, CoursesView, and AnalyticsAndReportsView render without overflow',
      (tester) async {
        const ws = WorkspaceState(
          loading: false,
          signedOut: false,
          raw: {
            'role': 'Teacher',
            'den': 'SIP1042',
            'scope': 'Diploma · Computer Engineering · Years 2–3',
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: buildNexoraTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    TimetableView(ws: ws),
                    CoursesView(ws: ws),
                    AnalyticsAndReportsView(ws: ws),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Academic performance'), findsOneWidget);
        expect(find.text('Diploma · K Scheme'), findsOneWidget);
      },
    );
  });
}
