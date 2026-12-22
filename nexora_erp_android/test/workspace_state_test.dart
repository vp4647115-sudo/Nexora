import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_erp/features/workspace/domain/workspace_state.dart';

void main() {
  group('WorkspaceState', () {
    test('computes roleIndex and displayName for all 3 roles', () {
      const student = WorkspaceState(
        raw: {
          'role': 'Student',
          'den': 'DEN2401001',
          'profileStudent': {
            'name': 'Aarav Sharma',
            'branch': 'Computer Engineering',
            'sem': '5',
          },
        },
      );
      expect(student.roleIndex, 0);
      expect(student.firstName, 'Aarav');
      expect(student.classCode, 'CO3A');

      const teacher = WorkspaceState(
        raw: {
          'role': 'Teacher',
          'den': 'SIP1042',
          'profileTeacher': {'name': 'Ananya Deshmukh'},
        },
      );
      expect(teacher.roleIndex, 1);
      expect(teacher.firstName, 'Ananya');

      const admin = WorkspaceState(
        raw: {
          'role': 'Admin',
          'den': 'ADM01',
          'root': true,
          'profileAdmin': {'name': 'Vaibhav Patil'},
        },
      );
      expect(admin.roleIndex, 2);
      expect(admin.isRoot, isTrue);
    });

    test('computes overall attendance percentage accurately', () {
      const ws = WorkspaceState(
        raw: {
          'role': 'Student',
          'den': 'DEN1',
          'roll': {
            'OS::2026-12-01': {'DEN1': 'Present'},
            'OS::2026-12-02': {'DEN1': 'Present'},
            'OS::2026-12-03': {'DEN1': 'Absent'},
            'OS::2026-12-04': {'DEN1': 'Present'},
          },
        },
      );
      expect(ws.overallAttendancePercent, 75.0);
    });

    test('filters pendingTasks excluding submitted work', () {
      final today = WorkspaceState.todayIso();
      final ws = WorkspaceState(
        raw: {
          'role': 'Student',
          'den': 'DEN1',
          'profileStudent': {
            'program': 'Diploma',
            'branch': 'Computer Engineering',
            'sem': '5',
            'div': 'A',
            'year': '2026–27',
          },
          'tasks': [
            [
              'Task 1',
              'Operating System',
              today,
              'Desc 1',
              '2026–27·Computer Engineering·5·CO3A',
            ],
            [
              'Task 2',
              'Software Engineering',
              today,
              'Desc 2',
              '2026–27·Computer Engineering·5·CO3A',
            ],
          ],
          'work': [
            ['Task 1', 'My answer', '', '2026–27·Computer Engineering·5·CO3A'],
          ],
        },
      );
      expect(ws.pendingTasks.length, 1);
      expect(ws.pendingTasks.first[0], 'Task 2');
    });
  });
}
