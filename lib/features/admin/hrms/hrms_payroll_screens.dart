// HRMS: Salary Structures, Monthly Payroll, Payslips, Payroll History
import 'package:material_ui/material_ui.dart';

import 'hrms_api.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

Widget _monthYear(int month, int year, void Function(int m, int y) onChanged) => Wrap(spacing: 8, runSpacing: 8, children: [
  HrDrop(value: hrMonths[month - 1], items: hrMonths, width: 130, onChanged: (v) => onChanged(hrMonths.indexOf(v) + 1, year)),
  HrDrop(value: '$year', items: [for (var y = DateTime.now().year - 3; y <= DateTime.now().year + 1; y++) '$y'], width: 90, onChanged: (v) => onChanged(month, int.parse(v))),
]);

// ═════════════════════════ SALARY STRUCTURES ═════════════════════════
class HrmsSalaryStructuresScreen extends StatefulWidget {
  const HrmsSalaryStructuresScreen({super.key});
  @override
  State<HrmsSalaryStructuresScreen> createState() => _HrmsSalaryStructuresScreenState();
}

class _HrmsSalaryStructuresScreenState extends State<HrmsSalaryStructuresScreen> {
  bool _loading = true, _demo = false;
  List<HrSalaryStructure> _list = [];
  List<HrEmployee> _emps = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.salaryStructures();
      final e = await HrmsService.employees();
      if (!mounted) return;
      setState(() {
        _list = r.items;
        _emps = e.items;
        _demo = r.demo || e.demo;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final without = _emps.where((e) => !_list.any((s) => s.employeeCode == e.code)).length;
    return HrmsScaffold(
      page: 'Salary Structures',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Structures', '${_list.length}', '', Icons.account_balance_wallet_outlined, color: Hr.blue),
          HrStat('Without Structure', '$without', 'employees', Icons.person_off_outlined, color: without > 0 ? Hr.red : Hr.green),
          HrStat('Monthly Gross', rs(_list.fold(0.0, (s, x) => s + x.gross)), '', Icons.trending_up_rounded, color: Hr.green),
          HrStat('Monthly Net', rs(_list.fold(0.0, (s, x) => s + x.net)), '', Icons.payments_outlined, color: Hr.teal),
        ]),
        const SizedBox(height: 12),
        HrSection(
          title: 'Salary Structures',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerRight, child: HrButton('Add Structure', Icons.add_rounded, () => _edit(null))),
            const SizedBox(height: 10),
            if (_list.isEmpty) const HrEmpty('No salary structures yet.'),
            for (final s in _list)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${s.employeeName} (${s.employeeCode})', style: const TextStyle(fontWeight: FontWeight.w900))),
                    IconButton(onPressed: () => _edit(s), icon: const Icon(Icons.edit_outlined, size: 19, color: Hr.blue)),
                  ]),
                  if (s.effectiveFrom.isNotEmpty) Text('Effective from ${s.effectiveFrom}', style: const TextStyle(fontSize: 11, color: Hr.slate)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Hr.pill('Basic ${rs(s.basic)}', Hr.slate),
                    Hr.pill('HRA ${rs(s.hra)}', Hr.slate),
                    Hr.pill('Conv. ${rs(s.conveyance)}', Hr.slate),
                    Hr.pill('Special ${rs(s.special)}', Hr.slate),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: Text('Gross ${rs(s.gross)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.green))),
                    Expanded(child: Text('Ded. ${rs(s.deductions)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.red))),
                    Expanded(child: Text('Net ${rs(s.net)}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w900, color: Hr.ink))),
                  ]),
                ]),
              ),
          ]),
        ),
      ],
    );
  }

  Future<void> _edit(HrSalaryStructure? old) async {
    if (_emps.isEmpty && old == null) return Hr.toast(context, 'No employees found.', error: true);
    var emp = old == null ? _emps.first : _emps.where((e) => e.code == old.employeeCode).firstOrNull;
    final c = {
      'basic': TextEditingController(text: old?.basic.toStringAsFixed(0) ?? ''),
      'hra': TextEditingController(text: old?.hra.toStringAsFixed(0) ?? ''),
      'conv': TextEditingController(text: old?.conveyance.toStringAsFixed(0) ?? ''),
      'special': TextEditingController(text: old?.special.toStringAsFixed(0) ?? ''),
      'pf': TextEditingController(text: old?.pf.toStringAsFixed(0) ?? ''),
      'esi': TextEditingController(text: old?.esi.toStringAsFixed(0) ?? ''),
      'tds': TextEditingController(text: old?.tds.toStringAsFixed(0) ?? ''),
      'other': TextEditingController(text: old?.other.toStringAsFixed(0) ?? ''),
    };
    final from = TextEditingController(text: old?.effectiveFrom ?? ymd(DateTime.now()));
    double v(String k) => double.tryParse(c[k]!.text.trim()) ?? 0;
    Widget f(String k, String label, StateSetter set) => Expanded(
      child: TextField(controller: c[k], keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: Hr.deco(label)),
    );
    await hrSheet(context, old == null ? 'Add Salary Structure' : 'Edit Salary Structure', (ctx, set) {
      final gross = v('basic') + v('hra') + v('conv') + v('special');
      final ded = v('pf') + v('esi') + v('tds') + v('other');
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (old == null)
          HrDrop(value: '${emp!.name} (${emp!.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (x) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == x)))
        else
          Text('${old.employeeName} (${old.employeeCode})', style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        TextField(
          controller: from,
          readOnly: true,
          decoration: Hr.deco('Effective from', Icons.event_outlined),
          onTap: () async {
            final d = await Hr.pickDate(ctx, DateTime.tryParse(from.text));
            if (d != null) set(() => from.text = ymd(d));
          },
        ),
        const SizedBox(height: 12),
        const Text('Earnings (monthly)', style: TextStyle(fontWeight: FontWeight.w800, color: Hr.green)),
        const SizedBox(height: 6),
        Row(children: [f('basic', 'Basic', set), const SizedBox(width: 8), f('hra', 'HRA', set)]),
        const SizedBox(height: 8),
        Row(children: [f('conv', 'Conveyance', set), const SizedBox(width: 8), f('special', 'Special allowance', set)]),
        const SizedBox(height: 12),
        const Text('Deductions (monthly)', style: TextStyle(fontWeight: FontWeight.w800, color: Hr.red)),
        const SizedBox(height: 6),
        Row(children: [f('pf', 'PF', set), const SizedBox(width: 8), f('esi', 'ESI', set)]),
        const SizedBox(height: 8),
        Row(children: [f('tds', 'TDS', set), const SizedBox(width: 8), f('other', 'Other', set)]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Hr.bg, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Expanded(child: Text('Gross ${rs(gross)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.green))),
            Expanded(child: Text('Ded. ${rs(ded)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.red))),
            Expanded(child: Text('Net ${rs(gross - ded)}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w900))),
          ]),
        ),
        const SizedBox(height: 14),
        HrButton('Save Structure', Icons.save_outlined, () async {
          if (v('basic') <= 0) return Hr.toast(ctx, 'Please enter the basic salary.', error: true);
          final s = HrSalaryStructure(
            id: old?.id ?? '',
            employeeName: old?.employeeName ?? emp!.name,
            employeeCode: old?.employeeCode ?? emp!.code,
            effectiveFrom: from.text,
            basic: v('basic'),
            hra: v('hra'),
            conveyance: v('conv'),
            special: v('special'),
            pf: v('pf'),
            esi: v('esi'),
            tds: v('tds'),
            other: v('other'),
          )..employeeId = (old != null && old.employeeId.isNotEmpty) ? old.employeeId : (emp?.id ?? _emps.where((e) => e.code == old?.employeeCode).map((e) => e.id).firstOrNull ?? '');
          try {
            final m = await HrmsService.saveSalaryStructure(s);
            if (ctx.mounted) Navigator.pop(ctx, true);
            if (mounted) Hr.toast(context, m);
            _load();
          } catch (x) {
            if (ctx.mounted) Hr.toast(ctx, Hr.err(x), error: true);
          }
        }),
      ]);
    });
  }
}

// ═════════════════════════ MONTHLY PAYROLL ═════════════════════════
class HrmsPayrollScreen extends StatefulWidget {
  const HrmsPayrollScreen({super.key, this.payslipsOnly = false});
  final bool payslipsOnly;
  @override
  State<HrmsPayrollScreen> createState() => _HrmsPayrollScreenState();
}

class _HrmsPayrollScreenState extends State<HrmsPayrollScreen> {
  bool _loading = true, _demo = false, _busy = false;
  int _month = DateTime.now().month, _year = DateTime.now().year;
  List<HrPayslip> _list = [];
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = widget.payslipsOnly ? await HrmsService.payslips(_month, _year) : await HrmsService.payroll(_month, _year);
      if (!mounted) return;
      setState(() {
        _list = r.items;
        _demo = r.demo;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// payroll run: submit → PUT payrolls/{id}/submit · approve/reject → PUT payrolls/{id}/review
  Future<void> _runAction(String a) async {
    final id = HrmsService.currentRun?.id ?? '';
    if (id.isEmpty) return;
    final label = a == 'submit' ? 'Submit payroll?' : (a == 'approve' ? 'Approve payroll?' : 'Reject payroll?');
    if (!await Hr.confirm(context, label, '${hrMonths[_month - 1]} $_year payroll.')) return;
    try {
      final m = a == 'submit' ? await HrmsService.submitPayroll(id) : await HrmsService.reviewPayroll(id, a == 'approve');
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _generate() async {
    if (_list.isNotEmpty && !await Hr.confirm(context, 'Generate again?', 'Unpaid payslips for ${hrMonths[_month - 1]} $_year will be re-calculated.')) return;
    setState(() => _busy = true);
    try {
      final m = await HrmsService.generatePayroll(_month, _year);
      if (!mounted) return;
      Hr.toast(context, m);
      await _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final shown = _list.where((p) => q.isEmpty || '${p.employeeName} ${p.employeeCode}'.toLowerCase().contains(q)).toList();
    final paid = _list.where((p) => p.status.toLowerCase() == 'paid');
    return HrmsScaffold(
      page: widget.payslipsOnly ? 'Payslips' : 'Monthly Payroll',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        if (!widget.payslipsOnly) ...[
          HrStatGrid([
            HrStat('Employees', '${_list.length}', '${hrMonths[_month - 1]} $_year', Icons.groups_outlined, color: Hr.slate),
            HrStat('Gross Payroll', rs(_list.fold(0.0, (s, p) => s + p.gross)), '', Icons.trending_up_rounded, color: Hr.green),
            HrStat('Net Payable', rs(_list.fold(0.0, (s, p) => s + p.net)), '', Icons.payments_outlined, color: Hr.blue),
            HrStat('Paid', '${paid.length} / ${_list.length}', rs(paid.fold(0.0, (s, p) => s + p.net)), Icons.verified_outlined, color: Hr.teal),
          ]),
          const SizedBox(height: 12),
        ],
        HrSection(
          title: widget.payslipsOnly ? 'Payslips — ${hrMonths[_month - 1]} $_year' : 'Monthly Payroll — ${hrMonths[_month - 1]} $_year',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              _monthYear(_month, _year, (m, y) {
                _month = m;
                _year = y;
                _load();
              }),
              if (!widget.payslipsOnly) HrButton(_busy ? 'Generating…' : 'Generate Payroll', Icons.calculate_outlined, _busy ? null : _generate),
              if (!widget.payslipsOnly && HrmsService.currentRun != null && HrmsService.currentRun!.id.isNotEmpty) ...[
                Hr.statusPill(HrmsService.currentRun!.status),
                OutlinedButton.icon(onPressed: () => _runAction('submit'), icon: const Icon(Icons.send_rounded, size: 16), label: const Text('Submit')),
                OutlinedButton.icon(onPressed: () => _runAction('approve'), icon: const Icon(Icons.check_circle_outline, size: 16, color: Hr.green), label: const Text('Approve')),
                OutlinedButton.icon(onPressed: () => _runAction('reject'), icon: const Icon(Icons.cancel_outlined, size: 16, color: Hr.red), label: const Text('Reject')),
              ],
            ]),
            const SizedBox(height: 8),
            TextField(controller: _q, onChanged: (_) => setState(() {}), decoration: Hr.deco('Search employee', Icons.search_rounded)),
            const SizedBox(height: 10),
            if (shown.isEmpty) HrEmpty(widget.payslipsOnly ? 'No payslips for this month. Generate payroll first.' : 'Payroll not generated for this month yet.'),
            for (final p in shown) _card(p),
          ]),
        ),
      ],
    );
  }

  Widget _card(HrPayslip p) => InkWell(
    onTap: () => _slip(p),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${p.employeeName} (${p.employeeCode})', style: const TextStyle(fontWeight: FontWeight.w900))),
          Hr.statusPill(p.status),
        ]),
        const SizedBox(height: 4),
        Text('Paid days ${p.paidDays.toStringAsFixed(1)} / ${p.workingDays.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11.5, color: Hr.slate)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Text('Gross ${rs(p.gross)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.green, fontSize: 12))),
          Expanded(child: Text('Ded. ${rs(p.deductions)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Hr.red, fontSize: 12))),
          Expanded(child: Text('Net ${rs(p.net)}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
        ]),
        if (!widget.payslipsOnly && p.status.toLowerCase() != 'paid')
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(onPressed: () => _pay(p), icon: const Icon(Icons.check_circle_outline, size: 18, color: Hr.green), label: const Text('Mark as Paid', style: TextStyle(color: Hr.green))),
          ),
      ]),
    ),
  );

  Future<void> _pay(HrPayslip p) async {
    if (!await Hr.confirm(context, 'Mark as paid?', '${rs(p.net)} to ${p.employeeName} for ${hrMonths[p.month - 1]} ${p.year}.')) return;
    try {
      final m = await HrmsService.markPaid(p);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  void _slip(HrPayslip p) => hrSheet(context, 'Payslip — ${hrMonths[p.month - 1]} ${p.year}', (c, s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.deep, Hr.maroon]), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Adi Shakti — Salary Slip', style: TextStyle(color: Hr.gold, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text('${p.employeeName} (${p.employeeCode})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        if (p.department.isNotEmpty) Text(p.department, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
      ]),
    ),
    const SizedBox(height: 12),
    hrKv('Working days', p.workingDays.toStringAsFixed(0)),
    hrKv('Paid days', p.paidDays.toStringAsFixed(1)),
    hrKv('Gross earnings', rs(p.gross), color: Hr.green),
    if (p.overtime > 0) hrKv('Overtime', rs(p.overtime), color: Hr.green),
    hrKv('Total deductions', rs(p.deductions), color: Hr.red),
    const Divider(),
    hrKv('Net pay', rs(p.net)),
    hrKv('Status', p.status, color: Hr.status(p.status)),
    if (p.paidOn != null) hrKv('Paid on', Hr.nice(p.paidOn)),
  ]));
}

// ═════════════════════════ PAYROLL HISTORY ═════════════════════════
class HrmsPayrollHistoryScreen extends StatefulWidget {
  const HrmsPayrollHistoryScreen({super.key});
  @override
  State<HrmsPayrollHistoryScreen> createState() => _HrmsPayrollHistoryScreenState();
}

class _HrmsPayrollHistoryScreenState extends State<HrmsPayrollHistoryScreen> {
  bool _loading = true, _demo = false;
  List<HrPayrollRun> _list = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.payrollHistory();
      if (!mounted) return;
      setState(() {
        _list = r.items;
        _demo = r.demo;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Payroll History',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      HrStatGrid([
        HrStat('Payroll Runs', '${_list.length}', '', Icons.history_rounded, color: Hr.slate),
        HrStat('Total Net Paid', rs(_list.fold(0.0, (s, r) => s + r.net)), '', Icons.payments_outlined, color: Hr.green),
      ]),
      const SizedBox(height: 12),
      HrSection(
        title: 'Payroll History',
        child: _list.isEmpty
            ? const HrEmpty('No payroll processed yet. Generate payroll from Monthly Payroll.')
            : Column(children: [
          for (final r in _list)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Hr.line))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${hrMonths[r.month - 1]} ${r.year}', style: const TextStyle(fontWeight: FontWeight.w900)),
                    Text('${r.employees} employees${r.processedOn == null ? '' : ' • ${Hr.nice(r.processedOn)}'}', style: const TextStyle(fontSize: 11, color: Hr.slate)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rs(r.net), style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text('Gross ${rs(r.gross)}', style: const TextStyle(fontSize: 10.5, color: Hr.slate)),
                ]),
                const SizedBox(width: 8),
                Hr.statusPill(r.status),
              ]),
            ),
        ]),
      ),
    ],
  );
}
