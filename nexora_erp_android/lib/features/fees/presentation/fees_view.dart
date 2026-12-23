import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/academic_catalog.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/services/native_services.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class FeesView extends ConsumerStatefulWidget {
  const FeesView({super.key});

  @override
  ConsumerState<FeesView> createState() => _FeesViewState();
}

class _FeesViewState extends ConsumerState<FeesView> {
  String _selectedStudentUid = '';
  bool _managingPlan = false;
  String _branch = '';
  int _year = 0;
  String _query = '';

  static String _money(num v) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(v);

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    if (ws.roleIndex == 1 || (ws.roleIndex == 2 && !_managingPlan)) {
      return _buildLedger(ws);
    }
    return _buildFeeDetail(ws);
  }

  Widget _buildLedger(WorkspaceState ws) {
    final scopeIdx = AcademicCatalog.scopes.indexOf(ws.scope);
    final bs = scopeIdx == 0
        ? AcademicCatalog.branches
        : [AcademicCatalog.branches[(scopeIdx - 1) % 3]];
    final ys = scopeIdx == 0
        ? [1]
        : scopeIdx > 3
        ? [1, 2, 3, 4]
        : [2, 3];
    const yearLabels = [
      'First year',
      'Second year',
      'Third year',
      'Fourth year',
    ];

    final students = ws.roster.where((p) {
      final yr = ((int.tryParse('${p['sem'] ?? 1}') ?? 1) / 2).ceil();
      final matchB = _branch.isEmpty || p['branch'] == _branch;
      final matchY = _year == 0 || yr == _year;
      final matchQ = '${p['name']} ${p['uid']}'.toLowerCase().contains(
        _query.trim().toLowerCase(),
      );
      return matchB && matchY && matchQ;
    }).toList();

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search by name or DEN ID',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  initialValue: _branch,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('All assigned'),
                    ),
                    ...bs.map(
                      (b) => DropdownMenuItem(value: b, child: Text(b)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _branch = v ?? ''),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _year,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('All years')),
                    ...ys.map(
                      (y) => DropdownMenuItem(
                        value: y,
                        child: Text(yearLabels[y - 1]),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _year = v ?? 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${students.length} students · Demo ledger',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          ...students.map((p) {
            final uid = p['uid'].toString();
            final plan = ws.plans[uid] is Map
                ? Map<String, dynamic>.from(ws.plans[uid] as Map)
                : {'total': 32000, 'parts': 2, 'start': '2026-12-15'};
            final total = (plan['total'] as num?)?.toInt() ?? 32000;
            final parts = (plan['parts'] as num?)?.toInt() ?? 2;
            final start = plan['start']?.toString() ?? '2026-12-15';
            final prefix = '$uid-$start-$total-$parts-';
            final exam = ws.examFee;
            final examOpen = exam != null && exam['open'] == true;
            final examAmt = examOpen
                ? (exam['amount'] as num?)?.toInt() ?? 0
                : 0;
            final amount = total + examAmt;
            var paid =
                (examOpen && ws.payments.containsKey('$uid-exam-${exam['id']}'))
                ? examAmt
                : 0;
            for (final k in ws.payments.keys) {
              if (k.startsWith(prefix)) {
                final segs = k.substring(prefix.length).split('-');
                if (segs.length == 2) {
                  final n = int.tryParse(segs[0]) ?? 1;
                  final i = int.tryParse(segs[1]) ?? 0;
                  paid += (total * (i + 1) ~/ n) - (total * i ~/ n);
                }
              }
            }
            final pct = amount > 0
                ? (1000 * paid / amount).round() / 10.0
                : 0.0;
            final yr = ((int.tryParse('${p['sem'] ?? 1}') ?? 1) / 2).ceil();

            return Container(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE7EBF4))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$uid · ${yearLabels[yr - 1]} · ${p['branch']}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: amount > 0 ? paid / amount : 0,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFEEF2FF),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Paid $pct%\n${_money(paid)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Unpaid ${(100 - pct).toStringAsFixed(1)}%\n${_money(amount - paid)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  if (ws.roleIndex == 2) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _selectedStudentUid = uid;
                        _managingPlan = true;
                      }),
                      child: const Text('Manage plan ›'),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFeeDetail(WorkspaceState ws) {
    final isAdmin = ws.roleIndex == 2;
    if (isAdmin && ws.roster.isEmpty) {
      return const NexoraCard(child: Text('No approved students yet.'));
    }

    final idFee = isAdmin
        ? (ws.roster.any((x) => x['uid'] == _selectedStudentUid)
              ? _selectedStudentUid
              : ws.roster.first['uid'].toString())
        : ws.den;

    final plan = ws.plans[idFee] is Map
        ? Map<String, dynamic>.from(ws.plans[idFee] as Map)
        : {'total': 32000, 'parts': 3, 'start': '2026-12-15'};
    final planTotal = (plan['total'] as num?)?.toInt() ?? 32000;
    final planParts = (plan['parts'] as num?)?.toInt() ?? 2;
    final start = plan['start']?.toString() ?? '2026-12-15';
    final feeKey =
        '$idFee-$start-$planTotal-${ws.plans[idFee] != null ? planParts : 2}';

    final locked = ws.payments.keys
        .where((k) => k.startsWith('$feeKey-'))
        .map((k) => k.substring(feeKey.length + 1).split('-').first)
        .firstOrNull;
    final split =
        int.tryParse(locked ?? '') ??
        ((ws.splits[feeKey] as num?)?.toInt() ?? 1).clamp(1, 3);

    final startDt = DateTime.tryParse('${start}T12:00:00Z') ?? DateTime.now();
    final bills = List.generate(split, (i) {
      final dt = startDt.add(Duration(days: 30 * i));
      return (
        key: '$feeKey-$split-$i',
        title: split == 1 ? 'Tuition' : 'Instalment ${i + 1}',
        amount: (planTotal * (i + 1) ~/ split) - (planTotal * i ~/ split),
        due: dt.toIso8601String().substring(0, 10),
      );
    });

    final exam = ws.examFee;
    if (exam != null && exam['open'] == true) {
      bills.add((
        key: '$idFee-exam-${exam['id']}',
        title: 'Examination fee',
        amount: (exam['amount'] as num?)?.toInt() ?? 0,
        due: exam['due']?.toString() ?? WorkspaceState.todayIso(),
      ));
    }

    final totalAll = bills.fold<int>(0, (s, b) => s + b.amount);
    final due = bills.fold<int>(
      0,
      (s, b) => s + (ws.payments.containsKey(b.key) ? 0 : b.amount),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isAdmin)
          TextButton(
            onPressed: () => setState(() => _managingPlan = false),
            child: const Text('← Fee overview'),
          ),
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAdmin)
                _buildAdminPlanForm(ws, idFee, plan, bills)
              else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        NexoraTokens.balanceGradientStart,
                        NexoraTokens.balanceGradientEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Outstanding balance',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _money(due),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.only(top: 12),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Colors.white24),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total fees ${_money(totalAll)}',
                              style: const TextStyle(color: Colors.white),
                            ),
                            Text(
                              'Paid ${_money(totalAll - due)}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (locked == null && planParts >= 2) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _splitBtn('Pay in full', split == 1, () {
                          ref.read(workspaceProvider.notifier).saveKey(
                            'splits',
                            {...ws.splits, feeKey: 1},
                            successMessage: 'Payment plan updated',
                          );
                        }),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _splitBtn('Instalments', split > 1, () {
                          ref.read(workspaceProvider.notifier).saveKey(
                            'splits',
                            {...ws.splits, feeKey: split > 1 ? split : 2},
                            successMessage: 'Payment plan updated',
                          );
                        }),
                      ),
                    ],
                  ),
                  if (split > 1 && planParts >= 3) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [2, 3].map((n) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: n == 2 ? 8 : 0),
                            child: _splitBtn('$n payments', split == n, () {
                              ref.read(workspaceProvider.notifier).saveKey(
                                'splits',
                                {...ws.splits, feeKey: n},
                                successMessage: 'Payment plan updated',
                              );
                            }),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ],
              const SizedBox(height: 14),
              ...bills.map((b) {
                final paidDate = ws.payments[b.key]?.toString();
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: NexoraTokens.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            b.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            _money(b.amount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        paidDate != null ? 'Paid · $paidDate' : 'Due ${b.due}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (!isAdmin)
                        TextButton(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          onPressed: () {
                            if (paidDate != null) {
                              _showReceipt(
                                ws,
                                idFee,
                                b.title,
                                _money(b.amount),
                                paidDate,
                              );
                            } else {
                              _confirmDemoPay(ws, b.key, b.title, b.amount);
                            }
                          },
                          child: Text(
                            paidDate != null ? 'Receipt' : 'Pay via Razorpay',
                            style: const TextStyle(
                              color: NexoraTokens.primaryBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 6),
              Text(
                'Demo only · No money is transferred.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _splitBtn(String label, bool active, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: active ? NexoraTokens.selectedSurface : Colors.white,
        foregroundColor: active
            ? NexoraTokens.primaryBlue
            : NexoraTokens.textPrimary,
        side: BorderSide(
          color: active ? NexoraTokens.primaryBlue : NexoraTokens.border,
        ),
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }

  Widget _buildAdminPlanForm(
    WorkspaceState ws,
    String idFee,
    Map<String, dynamic> plan,
    List<({String key, String title, int amount, String due})> bills,
  ) {
    final totalCtrl = TextEditingController(text: '${plan['total']}');
    final partsCtrl = TextEditingController(
      text: '${((plan['parts'] as num?)?.toInt() ?? 2).clamp(2, 3)}',
    );
    final startCtrl = TextEditingController(text: '${plan['start']}');
    final hasPaidTuition = bills.any(
      (b) => ws.payments.containsKey(b.key) && b.title != 'Examination fee',
    );
    final examOpen = ws.examFee?['open'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: idFee,
          isExpanded: true,
          items: ws.roster
              .map(
                (x) => DropdownMenuItem(
                  value: x['uid'].toString(),
                  child: Text('${x['name']} · ${x['uid']}'),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _selectedStudentUid = v);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: totalCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Tuition (₹)'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: partsCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Maximum instalments (2–3, 30 days apart)',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: startCtrl,
          decoration: const InputDecoration(
            labelText: 'First due date (YYYY-MM-DD)',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: hasPaidTuition
                    ? null
                    : () {
                        final t = int.tryParse(totalCtrl.text) ?? 32000;
                        final p = (int.tryParse(partsCtrl.text) ?? 2).clamp(
                          2,
                          3,
                        );
                        ref.read(workspaceProvider.notifier).saveKey('plans', {
                          ...ws.plans,
                          idFee: {
                            'total': t,
                            'parts': p,
                            'start': startCtrl.text,
                          },
                        });
                      },
                child: const Text('Save plan'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  if (examOpen) {
                    ref.read(workspaceProvider.notifier).saveKey('examFee', {
                      ...ws.examFee!,
                      'open': false,
                    });
                  } else {
                    _openExamFeeModal(ws);
                  }
                },
                child: Text(examOpen ? 'Close exam fee' : 'Enable exam fee'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openExamFeeModal(WorkspaceState ws) {
    final amtCtrl = TextEditingController(text: '1200');
    final dueCtrl = TextEditingController(text: WorkspaceState.dateOffset(7));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enable examination fee'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount in INR'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dueCtrl,
              decoration: const InputDecoration(
                labelText: 'Due Date (YYYY-MM-DD)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text) ?? 0;
              if (amt <= 0) return;
              Navigator.pop(ctx);
              ref.read(workspaceProvider.notifier).saveKey('examFee', {
                'open': true,
                'amount': amt,
                'due': dueCtrl.text,
                'posted': WorkspaceState.todayIso(),
                'id': DateTime.now().millisecondsSinceEpoch,
              }, successMessage: 'Fee notice published');
            },
            child: const Text('Publish fee notice'),
          ),
        ],
      ),
    );
  }

  void _confirmDemoPay(
    WorkspaceState ws,
    String key,
    String title,
    int amount,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$title · ${_money(amount)}'),
        content: Text(
          'Proceed to Razorpay Checkout for ${ws.displayName}? Payment will be verified by the NEXORA server before issuing a PDF receipt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final order = await ref
                    .read(apiClientProvider)
                    .createRazorpayOrder(
                      feeType: title == 'Examination fee'
                          ? 'EXAMINATION_FEE'
                          : 'TUITION_INSTALLMENT',
                      referenceId: key,
                      idempotencyKey:
                          '${ws.den}_${key}_${DateTime.now().millisecondsSinceEpoch}',
                    );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Razorpay Order ${order['orderId']} created. Complete checkout in Razorpay.',
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(NexoraErrorMapper.toUserMessage(e))),
                );
              }
            },
            child: const Text('Pay via Razorpay'),
          ),
        ],
      ),
    );
  }

  void _showReceipt(
    WorkspaceState ws,
    String idFee,
    String title,
    String amount,
    String paidDate,
  ) {
    final text = [
      'NEXORA ERP · Official Fee Receipt',
      ws.displayName,
      ws.academicYear,
      idFee,
      title,
      amount,
      paidDate,
      'Demo payment',
    ].join('\n');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fee receipt'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () => NativeServices.instance.shareText(
              text,
              subject: 'NEXORA Fee Receipt',
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text('Share receipt'),
          ),
        ],
      ),
    );
  }
}
