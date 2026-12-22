import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_erp/core/constants/academic_catalog.dart';

void main() {
  group('AcademicCatalog', () {
    test('limits sum to 30 marks across 10 questions', () {
      expect(AcademicCatalog.limits.length, 10);
      expect(AcademicCatalog.total(AcademicCatalog.limits), 30);
    });

    test('subjectsFor returns Diploma sem 5 Computer Engineering subjects', () {
      final subjects = AcademicCatalog.subjectsFor({
        'program': 'Diploma',
        'branch': 'Computer Engineering',
        'sem': '5',
      });
      expect(subjects, isNotEmpty);
      expect(subjects, contains('Operating System'));
      expect(subjects, contains('Cloud Computing'));
    });

    test('subjectsFor returns Engineering sem 1 subjects', () {
      final subjects = AcademicCatalog.subjectsFor({
        'program': 'Engineering',
        'branch': 'Mechanical Engineering',
        'sem': '1',
      });
      expect(subjects, contains('Calculus'));
      expect(subjects, contains('Engineering Mechanics'));
    });

    test('area resolves first year scope for Diploma sem 1-2', () {
      expect(
        AcademicCatalog.area({
          'program': 'Diploma',
          'branch': 'Civil Engineering',
          'sem': '2',
        }),
        'Diploma · First year · All branches',
      );
    });

    test('course and classCode format consistently', () {
      final p = {
        'program': 'Diploma',
        'branch': 'Computer Engineering',
        'sem': '5',
        'div': 'A',
        'year': '2026–27',
      };
      expect(
        AcademicCatalog.course(p),
        'Diploma|Computer Engineering|5|A|2026–27',
      );
      expect(AcademicCatalog.classCode(p), 'CO3A');
    });
  });
}
