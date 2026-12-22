/// Exact port of `Nexora-ERP/app/academic.ts`.
class AcademicCatalog {
  AcademicCatalog._();

  static const List<String> branches = [
    'Computer Engineering',
    'Mechanical Engineering',
    'Civil Engineering',
  ];

  static const List<String> programs = ['Diploma', 'Engineering'];

  static const List<int> limits = [2, 2, 4, 2, 4, 2, 4, 2, 4, 4];

  static int total(List<dynamic> marks) =>
      marks.fold<int>(0, (sum, item) => sum + (int.tryParse('$item') ?? 0));

  static final List<String> scopes = [
    'Diploma · First year · All branches',
    ...branches.map((b) => 'Diploma · $b · Years 2–3'),
    ...branches.map((b) => 'Engineering · $b'),
  ];

  static const List<List<String>> legacy = [
    [
      'Basic Mathematics|English|Computer Fundamentals|Engineering Graphics',
      'Applied Mathematics|Programming in C|Web Design|Basic Electronics',
      'Data Structures|Digital Techniques|Database Management|Object Oriented Programming',
      'Java Programming|Microprocessors|Data Communication|UI Design',
      'Operating Systems|Computer Networks|Database Management|Software Engineering|Web Development',
      'Cloud Computing|Emerging Trends|Mobile App Development|Project Work',
    ],
    [
      'Basic Mathematics|English|Engineering Graphics|Workshop Practice',
      'Applied Mathematics|Applied Mechanics|Materials Science|Engineering Drawing',
      'Thermal Engineering|Strength of Materials|Metrology|Manufacturing',
      'Fluid Mechanics|Theory of Machines|Machine Drawing|Production',
      'Machine Design|Industrial Hydraulics|Power Engineering|CAD',
      'Automobile Engineering|Refrigeration|Industrial Management|Project Work',
    ],
    [
      'Basic Mathematics|English|Engineering Graphics|Construction Materials',
      'Applied Mathematics|Surveying|Applied Mechanics|Building Drawing',
      'Concrete Technology|Building Construction|Highway Engineering|Surveying II',
      'Hydraulics|Geotechnical Engineering|Structural Analysis|Estimating',
      'Water Resources|Steel Structures|Transportation|Environmental Engineering',
      'Construction Management|Design of Structures|Contracts|Project Work',
    ],
  ];

  static const List<List<String>> degree = [
    [
      'Calculus|Applied Physics|Programming Fundamentals|Engineering Graphics',
      'Linear Algebra|Digital Systems|Object Oriented Programming|Engineering Chemistry',
      'Data Structures|Discrete Mathematics|Computer Organisation|Computer Graphics',
      'Operating Systems|Algorithms|Database Systems|Computer Networks',
      'Software Engineering|Theory of Computation|Web Technology|Data Science',
      'Artificial Intelligence|Cloud Computing|System Programming|Information Security',
      'Machine Learning|Distributed Systems|Data Analytics|Project I',
      'Deep Learning|Software Architecture|Project II|Internship',
    ],
    [
      'Calculus|Applied Physics|Engineering Mechanics|Engineering Graphics',
      'Linear Algebra|Material Science|Workshop Practice|Chemistry',
      'Thermodynamics|Fluid Mechanics|Strength of Materials|Manufacturing',
      'Kinematics|Heat Transfer|Machine Drawing|Metrology',
      'Machine Design|Dynamics|Refrigeration|CAD',
      'Robotics|Hydraulics|Industrial Engineering|Simulation',
      'Automotive Engineering|Mechatronics|Energy Systems|Project I',
      'Automation|Product Design|Project II|Internship',
    ],
    [
      'Calculus|Physics|Construction Materials|Engineering Graphics',
      'Linear Algebra|Surveying|Engineering Mechanics|Chemistry',
      'Geology|Concrete Technology|Fluid Mechanics|Structural Mechanics',
      'Transportation|Surveying II|Hydrology|Structural Analysis',
      'Soil Mechanics|Steel Structures|Water Supply|Construction Planning',
      'Foundation Engineering|Bridge Design|Environmental Engineering|Estimation',
      'Earthquake Engineering|Urban Planning|Remote Sensing|Project I',
      'Sustainable Construction|Contracts|Project II|Internship',
    ],
  ];

  static const _first =
      'Basic Mathematics|Basic Science|Communication Skills (English)|Engineering Graphics|ICT Fundamentals|Yoga and Meditation|Engineering Workshop Practice';
  static const _project =
      'Seminar and Project Initiation|Internship (12 weeks)';

  static const List<List<String>> core = [
    [
      _first,
      'Applied Mathematics|Basic Electrical and Electronics Engineering|Programming in C|Linux Basics|Web Page Designing|Professional Communication|Social and Life Skills',
      'Data Structure Using C|Database Management System|Digital Techniques|Object Oriented Programming Using C++|Computer Graphics|Data Structure Using Python',
      'Java Programming|Data Communication and Computer Network|Microprocessor Programming|Python Programming|UI / UX Design|Environmental Education and Sustainability',
      'Operating System|Software Engineering|Entrepreneurship Development and Startups|$_project',
      'Management|Emerging Trends in Computer Engineering and IT|Software Testing|Client Side Scripting|Mobile Application Development|Capstone Project',
    ],
    [
      _first,
      'Applied Mathematics|Engineering Mechanics|Engineering Drawing|Manufacturing Technology|Professional Communication|Social and Life Skills',
      'Strength of Materials|Thermal Engineering|Fluid Mechanics and Machinery|Mechanical Engineering Materials|Production Processes',
      'Theory of Machines|Metrology and Measurement|Fluid Power and Industrial Automation|Production Processes|Environmental Education and Sustainability',
      'Emerging Trends in Mechanical Engineering|Power Engineering|Automobile Engineering|$_project',
      'Management|Design of Machine Elements|Industrial Engineering and Quality Control|Industrial Hydraulics and Pneumatics|3D Modelling and Additive Manufacturing|Capstone Project',
    ],
    [
      _first,
      'Applied Mathematics|Engineering Mechanics|Surveying|Construction Materials|Professional Communication|Social and Life Skills',
      'Advanced Surveying|Highway Engineering|Strength of Materials|Concrete Technology|Building Construction',
      'Hydraulics|Geotechnical Engineering|Bridge and Tunnel Engineering|Building Planning and Drawing|Environmental Education and Sustainability',
      'Theory of Structure|Water Resource Engineering|Emerging Trends in Civil Engineering|Entrepreneurship Development and Startups|$_project',
      'Management|Design of RCC and Steel Structures|Estimating and Costing|Contracts and Accounts|Capstone Project',
    ],
  ];

  static const List<List<String>> electives = [
    [
      'Advance Computer Network|Cloud Computing|Data Analytics',
      'Digital Forensic and Hacking Techniques|Machine Learning|Network and Information Security|RESTful Web Designing and Internet Data Exchange',
    ],
    [
      'Product Design and Development|Heating Ventilation and Air Conditioning|Power Plant Engineering',
      'Computer Integrated Manufacturing Systems|Alternative Energy Sources and Energy Management|Cold Chain Management',
    ],
    [
      'Energy Conservation and Green Building|Precast and Prestressed Concrete Structures|Road Traffic Engineering',
      'Earthquake Resistant Building|Building Services|Solid Waste Management',
    ],
  ];

  static final List<List<String>> catalog = List.generate(core.length, (i) {
    return List.generate(core[i].length, (j) {
      final elec = (j >= 4 && j - 4 < electives[i].length)
          ? electives[i][j - 4]
          : '';
      return [core[i][j], elec].where((s) => s.isNotEmpty).join('|');
    });
  });

  static String area(Map<String, dynamic> p) {
    final program = p['program']?.toString() ?? 'Diploma';
    final branch = p['branch']?.toString() ?? branches.first;
    final sem = int.tryParse('${p['sem'] ?? 1}') ?? 1;
    final bi = branches.indexOf(branch).clamp(0, branches.length - 1);
    if (program == 'Engineering') return scopes[4 + bi];
    if (sem < 3) return scopes[0];
    return scopes[1 + bi];
  }

  static String course(Map<String, dynamic> p) {
    return [
      p['program'] ?? 'Diploma',
      p['branch'] ?? branches.first,
      p['sem'] ?? '1',
      p['div'] ?? 'A',
      p['year'] ?? '2026–27',
    ].join('|');
  }

  static List<String> subjectsFor(Map<String, dynamic> p) {
    final bi = branches.indexOf(p['branch']?.toString() ?? '');
    final sem = (int.tryParse('${p['sem'] ?? 1}') ?? 1) - 1;
    if (bi < 0 || sem < 0) return const [];
    final source = p['program'] == 'Engineering' ? degree : catalog;
    if (bi >= source.length || sem >= source[bi].length) return const [];
    return source[bi][sem].split('|');
  }

  static String classCode(Map<String, dynamic> p) {
    final bi = branches
        .indexOf(p['branch']?.toString() ?? branches.first)
        .clamp(0, 2);
    final sem = int.tryParse('${p['sem'] ?? 5}') ?? 5;
    final yr = (sem / 2).ceil();
    final div = p['div']?.toString() ?? 'A';
    return '${['CO', 'ME', 'CE'][bi]}$yr$div';
  }
}
