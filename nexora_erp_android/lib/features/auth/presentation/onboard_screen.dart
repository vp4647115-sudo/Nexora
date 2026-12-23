import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/academic_catalog.dart';
import '../../../core/network/nexora_api_client.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_logo.dart';
import '../../workspace/presentation/workspace_controller.dart';

class OnboardScreen extends ConsumerStatefulWidget {
  const OnboardScreen({super.key, required this.years});

  final List<String> years;

  @override
  ConsumerState<OnboardScreen> createState() => _OnboardScreenState();
}

class _OnboardScreenState extends ConsumerState<OnboardScreen> {
  int _step = 0;
  bool _busy = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailOtpCtrl = TextEditingController();
  final _phoneOtpCtrl = TextEditingController();
  final _enrolCtrl = TextEditingController();

  String _program = 'Diploma';
  String _branch = AcademicCatalog.branches.first;
  late String _year = widget.years.isNotEmpty ? widget.years.first : '2026–27';
  String _div = 'A';
  int _studyYear = 1;
  int _sem = 1;

  // OTP state per channel ('email' | 'phone')
  final Map<String, Map<String, dynamic>> _otp = {'email': {}, 'phone': {}};
  Timer? _ticker;
  int _nowMs = DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _nowMs = DateTime.now().millisecondsSinceEpoch);
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _emailOtpCtrl.dispose();
    _phoneOtpCtrl.dispose();
    _enrolCtrl.dispose();
    super.dispose();
  }

  bool _isVerified(String key) {
    final st = _otp[key]!;
    final until = (st['until'] as num?)?.toInt() ?? 0;
    return st['proof'] != null && until > _nowMs;
  }

  bool get _validPhone =>
      RegExp(r'^[6-9]\d{9}$')
          .hasMatch(_phoneCtrl.text.replaceAll(RegExp(r'\D'), ''));

  bool get _ready => _isVerified('email') && _validPhone;

  Future<void> _verifyChannel(String key, bool check) async {
    final value = key == 'phone'
        ? _phoneCtrl.text.replaceAll(RegExp(r'\D'), '')
        : _emailCtrl.text.trim();
    final st = _otp[key]!;
    final code = key == 'phone'
        ? _phoneOtpCtrl.text.trim()
        : _emailOtpCtrl.text.trim();

    setState(() {
      st['busy'] = true;
      st['message'] = null;
      _error = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final body = await api.postAction(check ? 'otpCheck' : 'otpSend', {
        'channel': key,
        'value': value,
        'challenge': st['challenge'],
        'code': code,
      });
      if (!mounted) return;
      setState(() {
        if (check && body is Map) {
          st['proof'] = body['proof'];
          st['until'] = body['until'];
          st['challenge'] = null;
        } else if (body is Map) {
          st['challenge'] = body['challenge'];
          st['retry'] = DateTime.now().millisecondsSinceEpoch + 60000;
          st['proof'] = null;
        }
      });
    } on NexoraApiException catch (e) {
      if (!mounted) return;
      setState(() => st['message'] = e.message);
    } finally {
      if (mounted) setState(() => st['busy'] = false);
    }
  }

  Future<void> _next() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!_isVerified('email')) {
      setState(() {
        _step = 0;
        _error = 'Verify your college email to continue.';
      });
      return;
    }
    if (!_validPhone) {
      setState(() {
        _step = 0;
        _error = 'Enter a valid 10-digit mobile number.';
      });
      return;
    }
    if (_step == 0 && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter your full name.');
      return;
    }
    if (_step == 1 && _enrolCtrl.text.trim().length < 3) {
      setState(() => _error = 'Enter your college enrolment number.');
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
      return;
    }

    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      final result = await api.postAction('register', {
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.replaceAll(RegExp(r'\D'), ''),
        'enrol': _enrolCtrl.text.trim(),
        'program': _program,
        'branch': _branch,
        'year': _year,
        'div': _div,
        'study': '$_studyYear',
        'sem': '$_sem',
        'teacher': false,
        'proofs': {
          'email': _otp['email']!['proof'],
          'phone': _otp['phone']!['proof'],
        },
      });
      if (!mounted) return;
      if (result is Map && result['error'] != null) {
        setState(() => _error = result['error'].toString());
      } else {
        setState(() => _step = 3);
      }
    } on NexoraApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = AcademicCatalog.subjectsFor({
      'program': _program,
      'branch': _branch,
      'sem': '$_sem',
    });
    final initials = _nameCtrl.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    const headings = [
      'Let’s get to know you',
      'What are you studying?',
      'Your semester at a glance',
      'Pending HOD approval',
    ];
    const helps = [
      'Verify your college email and enter your mobile number to continue.',
      'Your course determines which subjects appear.',
      'Check your class and subjects before saving.',
      'Please allow 24 hours for review. You can sign in only after approval.',
    ];
    const trailLabels = ['Profile', 'Course', 'Review'];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Masthead + animated scene
            Container(
              color: NexoraTokens.heroBackground,
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      const NexoraLogo(size: 28),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Student registration',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF34527F),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: _TokenCard(
                      key: ValueKey(_step),
                      step: _step,
                      initials: initials,
                      sem: _sem,
                      subjectCount: subjects.length,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(3, (i) {
                      final reached = i <= _step;
                      return Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: reached
                                  ? NexoraTokens.primaryButtonBlue
                                  : const Color(0xFFE1E8F4),
                            ),
                            alignment: Alignment.center,
                            child: i < _step
                                ? const Icon(
                                    Icons.check,
                                    size: 13,
                                    color: Colors.white,
                                  )
                                : Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: reached
                                          ? Colors.white
                                          : const Color(0xFF596981),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            trailLabels[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: reached
                                  ? NexoraTokens.primaryBlue
                                  : const Color(0xFF596981),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headings[_step],
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      helps[_step],
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    if (_step == 0) ...[
                      const Text(
                        'Full name',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        onChanged: (_) => setState(() => _error = null),
                        decoration: const InputDecoration(
                          hintText: 'Aarav Sharma',
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildContactField(
                        keyName: 'email',
                        label: 'College email',
                        controller: _emailCtrl,
                        otpController: _emailOtpCtrl,
                        hint: 'you@college.edu',
                        isPhone: false,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Mobile number (+91)',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        onChanged: (_) => setState(() => _error = null),
                        decoration: const InputDecoration(
                          hintText: '10-digit number',
                          counterText: '',
                        ),
                      ),
                    ] else if (_step == 1) ...[
                      const Text(
                        'Enrolment number',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _enrolCtrl,
                        decoration: const InputDecoration(hintText: '2401001'),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Programme',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _program,
                        items: AcademicCatalog.programs
                            .map(
                              (p) => DropdownMenuItem(value: p, child: Text(p)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _program = v;
                              _studyYear = 1;
                              _sem = 1;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Branch',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _branch,
                        items: AcademicCatalog.branches
                            .map(
                              (b) => DropdownMenuItem(value: b, child: Text(b)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _branch = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Academic year',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _year,
                                  items:
                                      (widget.years.isEmpty
                                              ? ['2026–27']
                                              : widget.years)
                                          .map(
                                            (y) => DropdownMenuItem(
                                              value: y,
                                              child: Text(y),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _year = v);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Division',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _div,
                                  items: const ['A', 'B', 'C']
                                      .map(
                                        (d) => DropdownMenuItem(
                                          value: d,
                                          child: Text(d),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _div = v);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Year of study',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children:
                            (_program == 'Engineering'
                                    ? [1, 2, 3, 4]
                                    : [1, 2, 3])
                                .map((n) {
                                  final selected = _studyYear == n;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: selected
                                              ? NexoraTokens.selectedSurface
                                              : Colors.white,
                                          side: BorderSide(
                                            color: selected
                                                ? NexoraTokens.primaryBlue
                                                : NexoraTokens.border,
                                          ),
                                        ),
                                        onPressed: () => setState(() {
                                          _studyYear = n;
                                          _sem = 2 * n - 1;
                                        }),
                                        child: Text('Year $n'),
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Semester',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [2 * _studyYear - 1, 2 * _studyYear].map((n) {
                          final selected = _sem == n;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: selected
                                      ? NexoraTokens.selectedSurface
                                      : Colors.white,
                                  side: BorderSide(
                                    color: selected
                                        ? NexoraTokens.primaryBlue
                                        : NexoraTokens.border,
                                  ),
                                ),
                                onPressed: () => setState(() => _sem = n),
                                child: Text('Sem $n'),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ] else if (_step == 2) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nameCtrl.text.trim(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_branch · $_year',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Year $_studyYear · Semester $_sem · Division $_div',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...subjects.map(
                        (s) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: NexoraTokens.toneGreen,
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(s)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your HOD will check these details before issuing access.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7FC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'After approval, we’ll email your DEN ID and temporary password to ${_emailCtrl.text.trim()}.',
                          style: const TextStyle(height: 1.5),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: NexoraTokens.errorText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        if (_step > 0 && _step < 3) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() => _step--),
                              icon: const Icon(Icons.chevron_left_rounded),
                              label: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: _step == 3
                              ? ElevatedButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Return to login'),
                                )
                              : ElevatedButton(
                                  onPressed: (_busy || !_ready) ? null : _next,
                                  child: Text(
                                    _busy
                                        ? 'Saving…'
                                        : _step == 2
                                        ? 'Submit for approval'
                                        : 'Continue',
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactField({
    required String keyName,
    required String label,
    required TextEditingController controller,
    required TextEditingController otpController,
    required String hint,
    required bool isPhone,
  }) {
    final st = _otp[keyName]!;
    final ok = _isVerified(keyName);
    final busy = st['busy'] == true;
    final retry = (st['retry'] as num?)?.toInt() ?? 0;
    final seconds = ((retry - _nowMs) / 1000).ceil().clamp(0, 60);
    final val = controller.text.trim();
    final valid = isPhone
        ? RegExp(r'^[6-9]\d{9}$').hasMatch(val.replaceAll(RegExp(r'\D'), ''))
        : RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(val);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !busy && !ok,
                keyboardType: isPhone
                    ? TextInputType.phone
                    : TextInputType.emailAddress,
                decoration: InputDecoration(hintText: hint),
                onChanged: (_) => setState(() {
                  st['challenge'] = null;
                  st['proof'] = null;
                  _error = null;
                }),
              ),
            ),
            const SizedBox(width: 8),
            if (ok)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F8EF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, size: 16, color: Color(0xFF087451)),
                    SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: TextStyle(
                        color: Color(0xFF087451),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFEDF3FF),
                    foregroundColor: NexoraTokens.primaryBlue,
                    side: const BorderSide(color: Color(0xFFD8E4FF)),
                  ),
                  onPressed: (!valid || busy || seconds > 0)
                      ? null
                      : () => _verifyChannel(keyName, false),
                  child: Text(
                    seconds > 0
                        ? '${seconds}s'
                        : st['challenge'] != null
                        ? 'Resend'
                        : busy
                        ? 'Sending…'
                        : 'Verify',
                  ),
                ),
              ),
          ],
        ),
        if (st['challenge'] != null && !ok) ...[
          const SizedBox(height: 8),
          Text(
            isPhone
                ? 'Enter the code sent by SMS to +91 $val. Valid for 5 minutes.'
                : 'Enter the code sent by email. Valid for 5 minutes.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    hintText: '6-digit OTP',
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() => st['message'] = null),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: (busy || otpController.text.trim().length != 6)
                    ? null
                    : () => _verifyChannel(keyName, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ],
        if (st['message'] != null) ...[
          const SizedBox(height: 6),
          Text(
            st['message'].toString(),
            style: const TextStyle(
              color: NexoraTokens.errorText,
              fontSize: 12.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _TokenCard extends StatelessWidget {
  const _TokenCard({
    super.key,
    required this.step,
    required this.initials,
    required this.sem,
    required this.subjectCount,
  });

  final int step;
  final String initials;
  final int sem;
  final int subjectCount;

  @override
  Widget build(BuildContext context) {
    if (step == 3) {
      return Container(
        width: 78,
        height: 78,
        decoration: const BoxDecoration(
          color: Color(0xFF067B62),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 42, color: Colors.white),
      );
    }

    final gradient = step == 1
        ? const LinearGradient(colors: [Color(0xFF875BF4), Color(0xFF5134CA)])
        : const LinearGradient(colors: [Color(0xFF3876FC), Color(0xFF1646C8)]);

    return Transform.rotate(
      angle: step == 1 ? 0.08 : -0.08,
      child: Container(
        width: 164,
        height: 88,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55295BDC),
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (step == 0) ...[
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9FBFF),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: initials.isEmpty
                    ? const Icon(
                        LucideIcons.userRound,
                        size: 22,
                        color: Color(0xFF2455CE),
                      )
                    : Text(
                        initials,
                        style: const TextStyle(
                          color: Color(0xFF2455CE),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Student',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(width: 54, height: 4, color: Colors.white54),
                  const SizedBox(height: 5),
                  Container(width: 34, height: 4, color: Colors.white54),
                ],
              ),
            ] else if (step == 1) ...[
              const Icon(LucideIcons.bookOpen, color: Colors.white, size: 30),
              const SizedBox(width: 10),
              Text(
                'Sem $sem',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ] else ...[
              const Icon(
                LucideIcons.graduationCap,
                color: Colors.white,
                size: 32,
              ),
              const SizedBox(width: 10),
              Text(
                '$subjectCount subjects',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
