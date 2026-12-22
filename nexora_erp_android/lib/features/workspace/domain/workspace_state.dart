import '../../../core/constants/academic_catalog.dart';

class WorkspaceState {
  const WorkspaceState({
    this.loading = true,
    this.busy = false,
    this.signedOut = true,
    this.mustChange = false,
    this.isOffline = false,
    this.pendingSyncCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
    this.toastMessage,
    this.raw = const {},
  });

  final bool loading;
  final bool busy;
  final bool signedOut;
  final bool mustChange;
  final bool isOffline;
  final int pendingSyncCount;
  final int? lastSyncedAt;
  final String? errorMessage;
  final String? toastMessage;
  final Map<String, dynamic> raw;

  String get role => raw['role']?.toString() ?? 'Student';
  int get roleIndex =>
      ['Student', 'Teacher', 'Admin'].indexOf(role).clamp(0, 2);
  String get den => raw['den']?.toString() ?? '';
  bool get isRoot => raw['root'] == true;
  String get scope => raw['scope']?.toString() ?? AcademicCatalog.scopes[1];
  int get minimumAttendance => (raw['minimum'] as num?)?.toInt() ?? 75;
  int get pendingCloud => (raw['pendingCloud'] as num?)?.toInt() ?? 0;
  String? get driveFolder => raw['driveFolder']?.toString();
  bool get driveReady => raw['driveReady'] == true;

  Map<String, dynamic> get profile {
    final key = 'profile$role';
    final p = raw[key];
    return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
  }

  Map<String, dynamic> get studentProfile {
    final p = roleIndex == 1 ? raw['profileTeacher'] : raw['profileStudent'];
    return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
  }

  Map<String, dynamic> get prefs {
    final key = 'prefs$role';
    final p = raw[key];
    return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
  }

  bool get muteNotifications => prefs['mute'] == true;

  String get displayName =>
      profile['name']?.toString() ??
      ['Aarav Sharma', 'Ananya Deshmukh', 'Neha Kulkarni'][roleIndex];

  String get firstName => displayName.split(' ').first;

  String get branch =>
      studentProfile['branch']?.toString() ?? AcademicCatalog.branches.first;

  int get sem => int.tryParse('${studentProfile['sem'] ?? 5}') ?? 5;
  int get yearOfStudy => (sem / 2).ceil();
  String get academicYear => studentProfile['year']?.toString() ?? '2026–27';
  String get div => studentProfile['div']?.toString() ?? 'A';
  String get program => studentProfile['program']?.toString() ?? 'Diploma';

  String get classCode => AcademicCatalog.classCode(studentProfile);

  String get classScopeKey => '$academicYear·$branch·$sem·$classCode';

  bool get isStandardClass {
    final bi = AcademicCatalog.branches.indexOf(branch);
    return program != 'Engineering' && bi == 0 && sem == 5;
  }

  List<List<dynamic>> get years {
    final list = raw['years'];
    if (list is List && list.isNotEmpty) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [
      ['2026–27', 'Current'],
      ['2025–26', 'Closed'],
    ];
  }

  List<Map<String, dynamic>> get directory {
    final list = raw['directory'];
    if (list is! List) return const [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  List<Map<String, dynamic>> get roster => directory
      .where((x) => x['role'] == 'Student' && x['status'] == 'Approved')
      .toList();

  List<Map<String, dynamic>> get faculty => directory
      .where((x) => x['role'] == 'Teacher' && x['status'] == 'Approved')
      .toList();

  List<Map<String, dynamic>> get pendingRequests =>
      directory.where((x) => x['status'] == 'Pending').toList();

  Map<String, dynamic> get roll =>
      raw['roll'] is Map ? Map<String, dynamic>.from(raw['roll'] as Map) : {};

  Map<String, dynamic> get draftRoll =>
      raw['draft'] is Map ? Map<String, dynamic>.from(raw['draft'] as Map) : {};

  Map<String, dynamic> get scores => raw['scores'] is Map
      ? Map<String, dynamic>.from(raw['scores'] as Map)
      : {};

  Map<String, dynamic> get gradesDraft => raw['grades'] is Map
      ? Map<String, dynamic>.from(raw['grades'] as Map)
      : {};

  Map<String, dynamic> get plans =>
      raw['plans'] is Map ? Map<String, dynamic>.from(raw['plans'] as Map) : {};

  Map<String, dynamic> get payments => raw['payments'] is Map
      ? Map<String, dynamic>.from(raw['payments'] as Map)
      : {};

  Map<String, dynamic> get splits => raw['splits'] is Map
      ? Map<String, dynamic>.from(raw['splits'] as Map)
      : {};

  Map<String, dynamic>? get examFee => raw['examFee'] is Map
      ? Map<String, dynamic>.from(raw['examFee'] as Map)
      : null;

  List<String> get subjects {
    if (studentProfile['branch'] != null) {
      final base = AcademicCatalog.subjectsFor(studentProfile);
      final extra = <String>{
        ...roll.keys.map((k) => k.split('::').first),
        ...scores.keys.map((k) => k.split('::').first),
      };
      return {...base, ...extra}.toList();
    }
    return const [
      'Operating Systems',
      'Computer Networks',
      'Database Management',
      'Software Engineering',
      'Web Development',
    ];
  }

  List<List<dynamic>> get allTasks {
    final list = raw['tasks'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    final today = todayIso();
    return [
      [
        'CPU Scheduling Algorithms',
        'Operating Systems',
        today,
        'Compare FCFS and round robin using a four-process example.',
      ],
      [
        'Network Topologies',
        'Computer Networks',
        dateOffset(1),
        'Draw and compare star, mesh and ring topologies.',
      ],
      [
        'SQL Queries – Practical 4',
        'Database Management',
        dateOffset(3),
        'Write five queries using joins and aggregate functions.',
      ],
      [
        'SRS Documentation',
        'Software Engineering',
        dateOffset(5),
        'Prepare an SRS for a library system.',
      ],
    ];
  }

  List<List<dynamic>> get tasks => allTasks.where((x) {
    final subOk = subjects.contains(x.length > 1 ? x[1] : '');
    final taskScope = x.length > 4 ? x[4]?.toString() : null;
    final scopeOk = taskScope == null
        ? isStandardClass
        : taskScope == classScopeKey;
    return subOk && scopeOk;
  }).toList();

  List<List<dynamic>> get allWork {
    final list = raw['work'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [];
  }

  List<List<dynamic>> get work => allWork.where((x) {
    final workScope = x.length > 3 ? x[3]?.toString() : null;
    return workScope == null ? isStandardClass : workScope == classScopeKey;
  }).toList();

  List<List<dynamic>> get pendingTasks => tasks
      .where((t) => !work.any((w) => w.isNotEmpty && w[0] == t[0]))
      .toList();

  List<List<dynamic>> get notes {
    final list = raw['notes'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [];
  }

  List<List<dynamic>> get notices {
    final list = raw['notices'];
    if (list is List) {
      return list
          .map((e) => List<dynamic>.from(e as List))
          .where(
            (n) => n.isNotEmpty && n[0] != 'Scholarship renewal window open',
          )
          .toList();
    }
    return [
      [
        'Winter examination timetable released',
        'Check Test for the subject schedule.',
        todayIso(),
      ],
      [
        'Campus placement workshop',
        'Seminar Hall A · 11:00 AM',
        dateOffset(-2),
      ],
    ];
  }

  List<List<dynamic>> get broadcast {
    final list = raw['broadcast'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get tests {
    final rawTests = raw['tests'];
    final source = rawTests is List
        ? rawTests.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        : List.generate(subjects.take(3).length, (i) {
            return <String, dynamic>{
              's': subjects[i],
              'scope': classScopeKey,
              'type': i == 0 ? 'Class test' : 'Normal test',
              'when': dateOffset(4 + i * 3),
              'at': '10:00',
              'room': 'Hall B',
              'info': 'Unit ${i + 1} · 30 minutes · 30 marks',
            };
          });
    return source
        .where(
          (x) =>
              subjects.contains(x['s']) &&
              (x['scope'] == null || x['scope'] == classScopeKey),
        )
        .toList()
      ..sort(
        (a, b) => '${a['when']}${a['at']}'.compareTo('${b['when']}${b['at']}'),
      );
  }

  List<List<dynamic>> get bulletins {
    final items = <List<dynamic>>[
      if (examFee?['open'] == true)
        [
          'Examination fee window open',
          '₹${examFee!['amount']} due by ${examFee!['due']}. Open Fees for details.',
          examFee!['posted']?.toString() ?? todayIso(),
        ],
      ...tests
          .where((t) => t['posted'] != null)
          .map(
            (t) => [
              '${t['type']} · ${t['s']}',
              '${t['when']} · ${t['at']} · ${t['room']} · ${t['info']}',
              t['posted'].toString(),
            ],
          ),
      ...broadcast,
      ...notices,
    ];
    items.sort((a, b) => '${b[2]}'.compareTo('${a[2]}'));
    return items;
  }

  List<List<dynamic>> get departments {
    final list = raw['departments'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [
      ['Computer Engineering', 'CO'],
      ['Mechanical Engineering', 'ME'],
      ['Civil Engineering', 'CE'],
    ];
  }

  List<List<dynamic>> get events {
    final list = raw['events'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return [
      ['Project review', dateOffset(2)],
      ['Department seminar', dateOffset(5)],
    ];
  }

  List<List<dynamic>> get targets {
    final list = raw['targets'];
    if (list is List) {
      return list.map((e) => List<dynamic>.from(e as List)).toList();
    }
    return const [];
  }

  double? get overallAttendancePercent {
    final allVals = <String>[];
    for (final entry in roll.values) {
      if (entry is Map) {
        for (final v in entry.values) {
          allVals.add(v.toString());
        }
      }
    }
    if (allVals.isEmpty) return null;
    final present = allVals.where((x) => x == 'Present').length;
    return (1000 * present / allVals.length).round() / 10.0;
  }

  Map<String, String> subjectAttendanceDays(String subject) {
    final map = <String, String>{};
    for (final entry in roll.entries) {
      if (entry.key.startsWith('$subject::') && entry.value is Map) {
        final v = (entry.value as Map)[den];
        if (v != null) {
          map[entry.key.split('::').last] = v.toString();
        }
      }
    }
    return map;
  }

  static String todayIso() => dateOffset(0);

  static String dateOffset(int days) {
    final ist = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final shifted = ist.add(Duration(days: days));
    return shifted.toIso8601String().substring(0, 10);
  }

  WorkspaceState copyWith({
    bool? loading,
    bool? busy,
    bool? signedOut,
    bool? mustChange,
    bool? isOffline,
    int? pendingSyncCount,
    int? lastSyncedAt,
    String? errorMessage,
    String? toastMessage,
    Map<String, dynamic>? raw,
    bool clearError = false,
    bool clearToast = false,
  }) {
    return WorkspaceState(
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      signedOut: signedOut ?? this.signedOut,
      mustChange: mustChange ?? this.mustChange,
      isOffline: isOffline ?? this.isOffline,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      toastMessage: clearToast ? null : (toastMessage ?? this.toastMessage),
      raw: raw ?? this.raw,
    );
  }
}
