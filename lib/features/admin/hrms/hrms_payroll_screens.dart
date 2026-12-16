// HRMS: Salary Structures, Monthly Payroll, Payslips, Payroll History
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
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

  String _empF = 'All Employees';

  /// latest revision of each employee (Increment / Revise are offered on it)
  Set<HrSalaryStructure> get _latest {
    final m = <String, HrSalaryStructure>{};
    for (final s in _list) {
      final k = s.employeeId.isNotEmpty ? s.employeeId : s.employeeCode;
      final o = m[k];
      if (o == null || s.revision > o.revision || (s.revision == o.revision && s.effectiveFrom.compareTo(o.effectiveFrom) > 0)) m[k] = s;
    }
    return m.values.toSet();
  }

  String _d(String v) => v.length >= 10 ? v.substring(0, 10) : v;

  @override
  Widget build(BuildContext context) {
    final active = _list.where((s) => s.active).toList();
    final without = _emps.where((e) => !_list.any((s) => s.employeeCode == e.code || (s.employeeId.isNotEmpty && s.employeeId == e.id))).length;
    final latest = _latest;
    final shown = _list.where((s) => _empF == 'All Employees' || '${s.employeeName} (${s.employeeCode})' == _empF).toList()
      ..sort((a, b) {
        final c = a.employeeName.compareTo(b.employeeName);
        return c != 0 ? c : b.revision != a.revision ? b.revision.compareTo(a.revision) : b.effectiveFrom.compareTo(a.effectiveFrom);
      });
    final incs = shown.where((s) => s.isIncrement).toList();
    return HrmsScaffold(
      page: 'Salary Structures',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Active Structures', '${active.length}', '${_list.length} revisions', Icons.account_balance_wallet_outlined, tone: Hr.blue),
          HrStat('Without Structure', '$without', 'employees', Icons.person_off_outlined, tone: without > 0 ? Hr.red : Hr.green),
          HrStat('Monthly Gross', rs(active.fold(0.0, (s, x) => s + x.gross)), 'active', Icons.trending_up_rounded, tone: Hr.green),
          HrStat('Monthly Net', rs(active.fold(0.0, (s, x) => s + x.net)), 'active', Icons.payments_outlined, tone: Hr.teal),
        ]),
        const SizedBox(height: 12),
        HrSection(
          title: 'Salary Structures & Revisions',
          icon: Icons.currency_rupee_rounded,
          subtitle: 'Historical revisions are preserved; new revisions apply from their effective date.',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              HrDrop(
                value: _empF,
                items: ['All Employees', ...{for (final e in _emps) '${e.name} (${e.code})', for (final s in _list) '${s.employeeName} (${s.employeeCode})'}],
                width: 220,
                onChanged: (v) => setState(() => _empF = v),
              ),
              HrButton('New Salary Revision', Icons.add_rounded, () => _edit(null)),
            ]),
            const SizedBox(height: 10),
            hrAdaptive(
              table: () => HrTable(
                columns: const ['Employee', 'Rev #', 'Effective From', 'Basic + HRA', 'Gross', 'Deductions', 'Net Salary', 'Status', 'Actions'],
                flex: const [4, 1, 2, 3, 2, 2, 2, 2, 4],
                empty: 'No salary structures yet.',
                rows: [
                  for (final s in shown)
                    [
                      hrEmpCell(s.employeeName, s.employeeCode),
                      hrCell(s.revision > 0 ? '#${s.revision}' : '—', mono: true),
                      hrCell(_d(s.effectiveFrom), mono: true),
                      hrCell('${rs(s.basic)} + ${rs(s.hra)}', mono: true),
                      hrCell(rs(s.gross), mono: true),
                      hrCell(rs(s.deductions), color: Hr.red, mono: true),
                      hrCell(rs(s.net), bold: true, mono: true),
                      Hr.statusPill(s.active ? 'Active' : 'Inactive'),
                      latest.contains(s)
                          ? Wrap(spacing: 4, runSpacing: 4, children: [
                              hrAct('Give Increment', Icons.trending_up_rounded, Hr.blue, () => _increment(s)),
                              hrIconAct(Icons.edit_outlined, Hr.maroon, 'Revise', () => _edit(s)),
                            ])
                          : const SizedBox(),
                    ],
                ],
              ),
              cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (shown.isEmpty) const HrEmpty('No salary structures yet.'),
                for (final s in shown)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: Hr.itemDeco(s.active ? null : Hr.slate),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      HrPersonHead(
                        s.employeeName,
                        s.employeeCode,
                        sub: [if (s.revision > 0) 'Rev #${s.revision}', if (s.effectiveFrom.isNotEmpty) 'From ${_d(s.effectiveFrom)}'].join('  •  '),
                        trailing: Hr.statusPill(s.active ? 'Active' : 'Inactive'),
                      ),
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        Hr.pill('Basic ${rs(s.basic)} + HRA ${rs(s.hra)}', Hr.slate),
                        for (final a in [...s.allowances, ...s.otherEarnings]) Hr.pill('${a.name} ${rs(a.amount)}', Hr.green),
                        for (final d in s.deductionItems) Hr.pill('${d.name} -${rs(d.amount)}', Hr.red),
                        if (s.isIncrement) Hr.pill('Increment +${rs(s.incrementAmount)}', Hr.amber),
                      ]),
                      const SizedBox(height: 10),
                      HrMoneyRow(rs(s.gross), rs(s.deductions), rs(s.net)),
                      if (latest.contains(s)) ...[
                        const SizedBox(height: 8),
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          hrAct('Give Increment', Icons.trending_up_rounded, Hr.green, () => _increment(s)),
                          hrAct('Revise', Icons.edit_outlined, Hr.maroon, () => _edit(s), solid: true),
                        ]),
                      ],
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        HrSection(
          title: 'Increment History',
          icon: Icons.trending_up_rounded,
          child: hrAdaptive(
            table: () => HrTable(
              columns: const ['Employee', 'Previous Salary', 'Increment', 'Percentage', 'New Salary', 'Effective From', 'Reason', 'Created By'],
              flex: const [4, 2, 2, 2, 2, 2, 3, 3],
              empty: 'No increments given yet.',
              rows: [
                for (final s in incs)
                  () {
                    final prev = s.previousGross > 0 ? s.previousGross : s.gross - s.incrementAmount;
                    final pct = s.incrementPercent > 0 ? s.incrementPercent : (prev > 0 ? s.incrementAmount * 100 / prev : 0);
                    return <Widget>[
                      hrEmpCell(s.employeeName, s.employeeCode),
                      hrCell(rs(prev), mono: true),
                      hrCell('+${rs(s.incrementAmount)}', color: Hr.green, mono: true),
                      hrCell('${pct.toStringAsFixed(pct == pct.roundToDouble() ? 0 : 1)}%', mono: true),
                      hrCell(rs(s.gross), bold: true, mono: true),
                      hrCell(_d(s.effectiveFrom), mono: true),
                      hrCell(s.remarks, color: Hr.slate),
                      hrCell(s.createdBy, color: Hr.slate),
                    ];
                  }(),
              ],
            ),
            cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (incs.isEmpty) const HrEmpty('No increments given yet.'),
              for (final s in incs) _incRow(s),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _incRow(HrSalaryStructure s) {
    final prev = s.previousGross > 0 ? s.previousGross : s.gross - s.incrementAmount;
    final pct = s.incrementPercent > 0 ? s.incrementPercent : (prev > 0 ? s.incrementAmount * 100 / prev : 0);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: Hr.itemDeco(Hr.green),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        HrPersonHead(s.employeeName, s.employeeCode, sub: 'Effective ${_d(s.effectiveFrom)}', trailing: Hr.pill('+${pct.toStringAsFixed(pct == pct.roundToDouble() ? 0 : 1)}%', Hr.green)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _mini('Previous', rs(prev), Hr.slate)),
          const Icon(Icons.arrow_forward_rounded, size: 16, color: Hr.gold),
          Expanded(child: _mini('Increment', '+${rs(s.incrementAmount)}', Hr.green)),
          const Icon(Icons.arrow_forward_rounded, size: 16, color: Hr.gold),
          Expanded(child: _mini('New salary', rs(s.gross), Hr.maroon)),
        ]),
        if (s.remarks.isNotEmpty || s.createdBy.isNotEmpty) ...[
          const SizedBox(height: 8),
          if (s.remarks.isNotEmpty) Hr.meta(Icons.notes_rounded, s.remarks),
          if (s.createdBy.isNotEmpty) Hr.meta(Icons.person_outline_rounded, 'By ${s.createdBy}'),
        ],
      ]),
    );
  }

  Widget _mini(String k, String v, Color c) => Column(children: [
    Text(k, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w700)),
    const SizedBox(height: 2),
    FittedBox(child: Text(v, style: TextStyle(fontWeight: FontWeight.w900, color: c))),
  ]);

  /// New revision: POST salary-structures (SalaryRevisionRequest)
  Future<void> _edit(HrSalaryStructure? old) async {
    if (_emps.isEmpty && old == null) return Hr.toast(context, 'No employees found.', error: true);
    var emp = old == null ? _emps.first : _emps.where((e) => e.code == old.employeeCode || e.id == old.employeeId).firstOrNull;
    String n(double v) => v == 0 ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    final basic = TextEditingController(text: n(old?.basic ?? 0));
    final hra = TextEditingController(text: n(old?.hra ?? 0));
    final remarks = TextEditingController();
    final from = TextEditingController(text: ymd(DateTime.now()));
    List<_Line> copy(List<HrSalaryLine>? l) => [for (final x in l ?? const <HrSalaryLine>[]) _Line(x.name, n(x.amount))];
    final allow = copy(old?.allowances), other = copy(old?.otherEarnings), ded = copy(old?.deductionItems);
    double v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;
    double sum(List<_Line> l) => l.fold(0.0, (a, x) => a + v(x.amount));
    await hrSheet(context, old == null ? 'Add Salary Structure' : 'Revise Salary Structure', (ctx, set) {
      final gross = v(basic) + v(hra) + sum(allow) + sum(other);
      final d = sum(ded);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (old == null)
          HrDrop(value: '${emp!.name} (${emp!.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (x) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == x)))
        else
          HrPersonHead(old.employeeName, old.employeeCode, sub: 'Current net ${rs(old.net)}'),
        const SizedBox(height: 12),
        TextField(
          controller: from,
          readOnly: true,
          decoration: Hr.deco('Effective from', Icons.event_outlined),
          onTap: () async {
            final p = await Hr.pickDate(ctx, DateTime.tryParse(from.text));
            if (p != null) set(() => from.text = ymd(p));
          },
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: basic, keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: Hr.deco('Basic salary *', Icons.currency_rupee_rounded))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: hra, keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: Hr.deco('HRA'))),
        ]),
        _lines('Allowances', 'e.g. Conveyance', allow, Hr.green, set),
        _lines('Other Earnings', 'e.g. Incentive', other, Hr.blue, set),
        _lines('Deductions', 'e.g. PF', ded, Hr.red, set),
        const SizedBox(height: 10),
        TextField(controller: remarks, decoration: Hr.deco('Remarks', Icons.notes_rounded)),
        const SizedBox(height: 12),
        HrMoneyRow(rs(gross), rs(d), rs(gross - d)),
        const SizedBox(height: 14),
        HrButton('Save Structure', Icons.save_outlined, () async {
          if (v(basic) <= 0) return Hr.toast(ctx, 'Please enter the basic salary.', error: true);
          if ([...allow, ...other, ...ded].any((x) => x.name.text.trim().isEmpty && v(x.amount) > 0)) return Hr.toast(ctx, 'Please enter a name for every salary line.', error: true);
          List<HrSalaryLine> out(List<_Line> l) => [for (final x in l) if (x.name.text.trim().isNotEmpty && v(x.amount) > 0) HrSalaryLine(x.name.text.trim(), v(x.amount))];
          final s = HrSalaryStructure(
            id: old?.id ?? '',
            employeeName: old?.employeeName ?? emp!.name,
            employeeCode: old?.employeeCode ?? emp!.code,
            effectiveFrom: from.text,
            basic: v(basic),
            hra: v(hra),
            remarks: remarks.text.trim(),
            allowances: out(allow),
            otherEarnings: out(other),
            deductionItems: out(ded),
          )..employeeId = (old != null && old.employeeId.isNotEmpty) ? old.employeeId : (emp?.id ?? '');
          if (s.employeeId.isEmpty) return Hr.toast(ctx, 'Employee id not found. Please refresh and try again.', error: true);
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

  Widget _lines(String title, String hint, List<_Line> list, Color color, StateSetter set) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.fromLTRB(10, 8, 4, 4),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.22))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(width: 4, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 12.5))),
        TextButton.icon(
          onPressed: () => set(() => list.add(_Line('', ''))),
          icon: Icon(Icons.add_rounded, size: 16, color: color),
          label: Text('Add', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ),
      ]),
      for (final l in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Expanded(flex: 3, child: TextField(controller: l.name, decoration: Hr.deco(hint))),
            const SizedBox(width: 6),
            Expanded(flex: 2, child: TextField(controller: l.amount, keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: Hr.deco('Amount'))),
            IconButton(onPressed: () => set(() => list.remove(l)), icon: const Icon(Icons.remove_circle_outline_rounded, color: Hr.red, size: 20)),
          ]),
        ),
    ]),
  );

  /// Increment: POST salary-structures (SalaryIncrementRequest). Amount or % of basic.
  Future<void> _increment(HrSalaryStructure s) async {
    final amt = TextEditingController();
    final pct = TextEditingController();
    final reason = TextEditingController();
    String f(double v) => v == 0 ? '' : v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    await hrSheet(context, 'Give Increment — ${s.employeeName}', (ctx, set) {
      final a = double.tryParse(amt.text.trim()) ?? 0;
      Widget cell(String k, String v, [Color c = Hr.ink]) => SizedBox(
        width: 120,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w700)),
          Text(v, style: TextStyle(fontWeight: FontWeight.w900, color: c)),
        ]),
      );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        HrPersonHead(s.employeeName, s.employeeCode, sub: s.revision > 0 ? 'Current Rev #${s.revision}' : ''),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            cell('Basic', rs(s.basic)),
            cell('HRA', rs(s.hra)),
            cell('Allowances', rs(s.allowances.fold(0.0, (x, l) => x + l.amount) + s.otherEarnings.fold(0.0, (x, l) => x + l.amount))),
            cell('Deductions', rs(s.deductions), Hr.red),
            cell('Current Gross', rs(s.gross), Hr.green),
            cell('Current Net', rs(s.net), Hr.maroon),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: amt,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => set(() => pct.text = s.basic > 0 ? f((double.tryParse(v) ?? 0) * 100 / s.basic) : ''),
              decoration: Hr.deco('Increment amount (₹)', Icons.currency_rupee_rounded),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: pct,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => set(() => amt.text = f(((double.tryParse(v) ?? 0) * s.basic / 100).roundToDouble())),
              decoration: Hr.deco('Increment %', Icons.percent_rounded),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('PREVIOUS SALARY', style: TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: Hr.slate)),
                const SizedBox(height: 4),
                Text('Gross ${rs(s.gross)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('Net ${rs(s.net)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.deep, Hr.maroon]), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('NEW SALARY PREVIEW', style: TextStyle(fontSize: 10, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: Hr.gold)),
                const SizedBox(height: 4),
                Text('Basic ${rs(s.basic + a)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                Text('Gross ${rs(s.gross + a)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                Text('Net ${rs(s.net + a)}', style: const TextStyle(fontWeight: FontWeight.w900, color: Hr.gold)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        TextField(controller: reason, maxLines: 2, decoration: Hr.deco('Increment reason * (annual appraisal, role upgrade…)', Icons.notes_rounded)),
        const SizedBox(height: 6),
        const Text('The effective date is set automatically to the 1st of next month.', style: TextStyle(fontSize: 11.5, color: Hr.slate, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        HrButton('Apply Increment', Icons.trending_up_rounded, () async {
          if (a <= 0) return Hr.toast(ctx, 'Please enter an increment amount or percentage.', error: true);
          if (reason.text.trim().isEmpty) return Hr.toast(ctx, 'Please enter the reason.', error: true);
          if (s.employeeId.isEmpty) return Hr.toast(ctx, 'Employee id not found. Please refresh and try again.', error: true);
          try {
            final m = await HrmsService.giveIncrement(s, a, reason.text.trim());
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

class _Line {
  final TextEditingController name, amount;
  _Line(String n, String a)
      : name = TextEditingController(text: n),
        amount = TextEditingController(text: a);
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
  List<HrEmployee> _emps = [];
  List<String> _errors = [];
  String _status = 'All Statuses', _emp = 'All Employees';
  final _q = TextEditingController();

  static const _statuses = ['All Statuses', 'Draft', 'Pending Approval', 'Approved', 'Paid', 'Rejected'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  HrEmployee? get _selEmp => _emps.where((e) => '${e.name} (${e.code})' == _emp).firstOrNull;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final e = _emps.isEmpty ? await HrmsService.employees() : null;
      if (e != null) _emps = e.items;
      if (widget.payslipsOnly && _emp == 'All Employees' && _emps.isNotEmpty) _emp = '${_emps.first.name} (${_emps.first.code})';
      final r = widget.payslipsOnly ? await HrmsService.payslips(_month, _year, employeeId: _selEmp?.id) : await HrmsService.payroll(_month, _year);
      if (!mounted) return;
      setState(() {
        _list = r.items;
        _demo = r.demo || (e?.demo ?? false);
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _st(HrPayslip p) => p.status.toLowerCase();
  bool _isPending(HrPayslip p) => _st(p).contains('pending') || _st(p).contains('submit');
  bool _isDraft(HrPayslip p) => _st(p).contains('draft') || _st(p) == 'generated' || _st(p) == 'processed';
  double _sumNet(Iterable<HrPayslip> l) => l.fold(0.0, (s, p) => s + p.net);

  /// payroll run (older servers): submit → PUT payrolls/{id}/submit · approve/reject → PUT payrolls/{id}/review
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

  /// POST payrolls/generate {month, year, submitForApproval}
  Future<void> _generate() async {
    var submit = false;
    final go = await hrSheet(context, 'Generate Payroll', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${hrMonths[_month - 1]} $_year', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Hr.maroon)),
      const SizedBox(height: 6),
      const Text('Payroll is calculated from attendance, approved leaves, overtime and each employee\'s salary structure. Draft payrolls are re-calculated.', style: TextStyle(fontSize: 12, color: Hr.slate, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: submit, onChanged: (v) => set(() => submit = v), title: const Text('Submit for approval right away', style: TextStyle(fontWeight: FontWeight.w800))),
      const SizedBox(height: 10),
      HrButton('Generate Payroll', Icons.calculate_outlined, () => Navigator.pop(c, true)),
    ]));
    if (go != true) return;
    setState(() => _busy = true);
    try {
      final (m, errs) = await HrmsService.generatePayrollWithErrors(_month, _year, submitForApproval: submit);
      if (!mounted) return;
      setState(() => _errors = errs);
      Hr.toast(context, m);
      await _load();
    } catch (x) {
      if (mounted) {
        setState(() => _errors = [Hr.err(x)]);
        Hr.toast(context, Hr.err(x), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// POST payrolls/reconcile-payments
  Future<void> _reconcile() async {
    if (!await Hr.confirm(context, 'Reconcile payments?', 'Payment records will be matched with payrolls and statuses will be updated.')) return;
    try {
      final m = await HrmsService.reconcilePayments();
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  /// GET / PUT payroll/config
  Future<void> _rules() async {
    Map<String, dynamic> cfg;
    try {
      cfg = await HrmsService.payrollConfig();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
      return;
    }
    if (!mounted) return;
    const skip = {'id', '_id', 'companyId', 'createdAt', 'updatedAt', 'createdBy', 'updatedBy', '__v'};
    final keys = cfg.keys.where((k) => !skip.contains(k) && (cfg[k] is num || cfg[k] is String || cfg[k] is bool)).toList();
    final ctrl = {for (final k in keys) if (cfg[k] is! bool) k: TextEditingController(text: '${cfg[k]}')};
    final flags = {for (final k in keys) if (cfg[k] is bool) k: cfg[k] as bool};
    String label(String k) {
      final w = k.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}').replaceAll('_', ' ');
      return w.isEmpty ? k : w[0].toUpperCase() + w.substring(1);
    }
    await hrSheet(context, 'Payroll Rules', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (keys.isEmpty) const HrEmpty('No payroll rules found on the server.'),
      for (final k in keys)
        if (flags.containsKey(k))
          SwitchListTile(contentPadding: EdgeInsets.zero, value: flags[k]!, onChanged: (v) => set(() => flags[k] = v), title: Text(label(k), style: const TextStyle(fontWeight: FontWeight.w800)))
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(controller: ctrl[k], keyboardType: cfg[k] is num ? const TextInputType.numberWithOptions(decimal: true) : null, decoration: Hr.deco(label(k))),
          ),
      const SizedBox(height: 6),
      if (keys.isNotEmpty)
        HrButton('Save Rules', Icons.save_outlined, () async {
          final body = Map<String, dynamic>.from(cfg)..removeWhere((k, v) => skip.contains(k));
          for (final k in keys) {
            if (flags.containsKey(k)) {
              body[k] = flags[k];
            } else if (cfg[k] is num) {
              body[k] = num.tryParse(ctrl[k]!.text.trim()) ?? cfg[k];
            } else {
              body[k] = ctrl[k]!.text.trim();
            }
          }
          try {
            final m = await HrmsService.savePayrollConfig(body);
            if (c.mounted) Navigator.pop(c, true);
            if (mounted) Hr.toast(context, m);
          } catch (x) {
            if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
          }
        }),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final shown = _list.where((p) {
      if (q.isNotEmpty && !'${p.employeeName} ${p.employeeCode}'.toLowerCase().contains(q)) return false;
      if (!widget.payslipsOnly && _status != 'All Statuses') {
        final f = _status.toLowerCase();
        if (f == 'pending approval' ? !_isPending(p) : f == 'draft' ? !_isDraft(p) : _st(p) != f) return false;
      }
      if (!widget.payslipsOnly && _emp != 'All Employees' && '${p.employeeName} (${p.employeeCode})' != _emp) return false;
      return true;
    }).toList();
    final paid = _list.where((p) => _st(p) == 'paid');
    final approved = _list.where((p) => _st(p) == 'approved');
    final draftPending = _list.where((p) => _isDraft(p) || _isPending(p));
    final empItems = ['All Employees', for (final e in _emps) '${e.name} (${e.code})'];
    return HrmsScaffold(
      page: widget.payslipsOnly ? 'Payslips' : 'Monthly Payroll',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        if (!widget.payslipsOnly) ...[
          HrStatGrid([
            HrStat('Total Payroll Records', '${_list.length}', '${hrMonths[_month - 1]} $_year', Icons.groups_outlined, tone: Hr.slate),
            HrStat('Draft / Pending', '${draftPending.length}', rs(_sumNet(draftPending)), Icons.pending_actions_outlined, tone: Hr.amber),
            HrStat('Approved (Ready to Pay)', '${approved.length}', rs(_sumNet(approved)), Icons.verified_user_outlined, tone: Hr.blue),
            HrStat('Paid', '${paid.length} / ${_list.length}', rs(_sumNet(paid)), Icons.verified_outlined, tone: Hr.green),
            HrStat('Approved Payable Amount', rs(_sumNet(approved)), 'ready to pay', Icons.account_balance_outlined, tone: Hr.maroon),
          ]),
          const SizedBox(height: 10),
          _breakdown(),
          const SizedBox(height: 12),
        ],
        HrSection(
          title: widget.payslipsOnly ? 'Employee Payslips' : 'Monthly Payroll — ${hrMonths[_month - 1]} $_year',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.payslipsOnly) ...[
              const Text('Made only from finalized (Approved / Paid) payrolls.', style: TextStyle(fontSize: 11.5, color: Hr.slate, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
            ],
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              _monthYear(_month, _year, (m, y) {
                _month = m;
                _year = y;
                _errors = [];
                _load();
              }),
              if (!widget.payslipsOnly) HrDrop(value: _status, items: _statuses, width: 160, onChanged: (v) => setState(() => _status = v)),
              if (empItems.length > 1 || !widget.payslipsOnly)
                HrDrop(
                  value: empItems.contains(_emp) ? _emp : empItems.first,
                  items: widget.payslipsOnly ? empItems.skip(1).toList().isEmpty ? empItems : empItems.skip(1).toList() : empItems,
                  width: 220,
                  onChanged: (v) {
                    setState(() => _emp = v);
                    if (widget.payslipsOnly) _load();
                  },
                ),
            ]),
            if (!widget.payslipsOnly) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                OutlinedButton.icon(onPressed: _reconcile, icon: const Icon(Icons.sync_rounded, size: 16), label: const Text('Reconcile Payments')),
                OutlinedButton.icon(onPressed: _rules, icon: const Icon(Icons.settings_outlined, size: 16), label: const Text('Payroll Rules')),
                HrButton(_busy ? 'Generating…' : 'Generate Payroll', Icons.play_arrow_rounded, _busy ? null : _generate),
                if (HrmsService.currentRun != null && HrmsService.currentRun!.id.isNotEmpty) ...[
                  Hr.statusPill(HrmsService.currentRun!.status),
                  OutlinedButton.icon(onPressed: () => _runAction('submit'), icon: const Icon(Icons.send_rounded, size: 16), label: const Text('Submit')),
                  OutlinedButton.icon(onPressed: () => _runAction('approve'), icon: const Icon(Icons.check_circle_outline, size: 16, color: Hr.green), label: const Text('Approve')),
                  OutlinedButton.icon(onPressed: () => _runAction('reject'), icon: const Icon(Icons.cancel_outlined, size: 16, color: Hr.red), label: const Text('Reject')),
                ],
              ]),
            ],
            if (_errors.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                decoration: BoxDecoration(color: Hr.red.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.red.withValues(alpha: 0.3))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.error_outline_rounded, size: 18, color: Hr.red)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final e in _errors.take(8)) Text(e, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Hr.red)),
                      if (_errors.length > 8) Text('+${_errors.length - 8} more', style: const TextStyle(fontSize: 11.5, color: Hr.red)),
                    ]),
                  ),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _errors = []), icon: const Icon(Icons.close_rounded, size: 18, color: Hr.red)),
                ]),
              ),
            ],
            const SizedBox(height: 8),
            TextField(controller: _q, onChanged: (_) => setState(() {}), decoration: Hr.deco('Search employee', Icons.search_rounded)),
            const SizedBox(height: 10),
            hrAdaptive(
              table: () => _table(shown),
              cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (shown.isEmpty) HrEmpty(widget.payslipsOnly ? 'No finalized payslips available.' : 'Payroll not generated for this month yet.'),
                for (final p in shown) _card(p),
              ]),
            ),
          ]),
        ),
      ],
    );
  }

  /// Status amount breakdown: Draft · Pending Approval · Approved · Paid · Rejected
  Widget _breakdown() {
    final items = [
      ('Draft', _sumNet(_list.where(_isDraft)), Hr.slate),
      ('Pending Approval', _sumNet(_list.where(_isPending)), Hr.amber),
      ('Approved', _sumNet(_list.where((p) => _st(p) == 'approved')), Hr.blue),
      ('Paid', _sumNet(_list.where((p) => _st(p) == 'paid')), Hr.green),
      ('Rejected', _sumNet(_list.where((p) => _st(p) == 'rejected')), Hr.red),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: Hr.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('STATUS AMOUNT BREAKDOWN', style: TextStyle(fontSize: 10.5, letterSpacing: 0.8, fontWeight: FontWeight.w900, color: Hr.goldDark)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (k, v, c) in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: c.withValues(alpha: 0.25))),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$k  ', style: const TextStyle(fontSize: 11.5, color: Hr.slate, fontWeight: FontWeight.w700)),
                TextSpan(text: rs(v), style: TextStyle(fontSize: 12.5, color: c, fontWeight: FontWeight.w900)),
              ])),
            ),
        ]),
      ]),
    );
  }

  String _n(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);

  /// Web-style payroll table (laptop / web)
  Widget _table(List<HrPayslip> shown) => HrTable(
    columns: const ['Employee', 'Paid / LOP', 'Gross Salary', 'Half-day Ded.', 'Absent / LOP Ded.', 'Other Ded.', 'Total Ded.', 'OT (Hrs / Amt)', 'Net Payable', 'Status', 'Actions'],
    flex: const [4, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3],
    minColWidth: 95,
    empty: widget.payslipsOnly ? 'No finalized payslips available.' : 'Payroll not generated for this month yet.',
    rows: [
      for (final p in shown)
        [
          hrEmpCell(p.employeeName, p.employeeCode),
          hrCell('${_n(p.paidDays)} / ${_n(p.lopDays)}', mono: true),
          hrCell(rs(p.gross), mono: true),
          hrCell(rs(p.halfDayDed), color: Hr.red, mono: true),
          hrCell(rs(p.absentDed), color: Hr.red, mono: true),
          hrCell(rs(p.otherDed), color: Hr.red, mono: true),
          hrCell(rs(p.deductions), color: Hr.red, mono: true),
          hrCell('${_n(p.otHours)}h / ${rs(p.overtime)}', mono: true),
          hrCell(rs(p.net), bold: true, mono: true),
          Hr.statusPill(p.status),
          Wrap(spacing: 2, runSpacing: 2, children: [
            hrIconAct(Icons.visibility_outlined, Hr.slate, 'View', () => _slip(p)),
            if (!widget.payslipsOnly && HrmsService.currentRun == null && p.payrollId.isNotEmpty) ...[
              if (_isDraft(p) || _st(p) == 'rejected') hrIconAct(Icons.send_rounded, Hr.blue, 'Submit for approval', () => _rowDo(p, 'submit')),
              if (_isPending(p)) ...[
                hrIconAct(Icons.check_rounded, Hr.green, 'Approve', () => _rowDo(p, 'approve')),
                hrIconAct(Icons.close_rounded, Hr.red, 'Reject', () => _rowDo(p, 'reject')),
              ],
            ],
            if (!widget.payslipsOnly && (_st(p) == 'approved' || (HrmsService.currentRun != null && _st(p) != 'paid')))
              hrIconAct(Icons.payments_outlined, Hr.green, 'Mark as Paid', () => _pay(p)),
          ]),
        ],
    ],
  );

  Widget _card(HrPayslip p) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: Hr.itemDeco(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      HrPersonHead(
        p.employeeName,
        p.employeeCode,
        sub: 'Paid / LOP  ${p.paidDays.toStringAsFixed(p.paidDays == p.paidDays.roundToDouble() ? 0 : 1)} / ${p.lopDays.toStringAsFixed(p.lopDays == p.lopDays.roundToDouble() ? 0 : 1)}',
        trailing: Hr.statusPill(p.status),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        if (p.halfDayDed > 0) Hr.pill('Half-day -${rs(p.halfDayDed)}', Hr.red),
        if (p.absentDed > 0) Hr.pill('Absent / LOP -${rs(p.absentDed)}', Hr.red),
        if (p.otherDed > 0) Hr.pill('Other -${rs(p.otherDed)}', Hr.red),
        if (p.otHours > 0 || p.overtime > 0) Hr.pill('OT ${p.otHours}h / ${rs(p.overtime)}', Hr.green),
      ]),
      const SizedBox(height: 8),
      HrMoneyRow(rs(p.gross), rs(p.deductions), rs(p.net)),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.end, runSpacing: 6, children: [
        hrAct('View', Icons.visibility_outlined, Hr.slate, () => _slip(p)),
        if (!widget.payslipsOnly && HrmsService.currentRun == null && p.payrollId.isNotEmpty) ..._rowActions(p),
        if (!widget.payslipsOnly && (_st(p) == 'approved' || (HrmsService.currentRun != null && _st(p) != 'paid')))
          hrAct('Mark as Paid', Icons.check_circle_outline, Hr.green, () => _pay(p), solid: true),
      ]),
    ]),
  );

  /// Per-employee payroll: Draft / Rejected -> Submit · Pending -> Approve / Reject
  List<Widget> _rowActions(HrPayslip p) {
    if (_isPending(p)) {
      return [
        hrAct('Reject', Icons.cancel_outlined, Hr.red, () => _rowDo(p, 'reject')),
        hrAct('Approve', Icons.check_rounded, Hr.green, () => _rowDo(p, 'approve')),
      ];
    }
    if (_isDraft(p) || _st(p) == 'rejected') return [hrAct('Submit', Icons.send_rounded, Hr.blue, () => _rowDo(p, 'submit'))];
    return const [];
  }

  Future<void> _rowDo(HrPayslip p, String a) async {
    final note = TextEditingController();
    final go = await hrSheet(context, a == 'submit' ? 'Submit for Approval' : (a == 'approve' ? 'Approve Payroll' : 'Reject Payroll'), (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrPersonHead(p.employeeName, p.employeeCode, sub: '${hrMonths[p.month - 1]} ${p.year}  •  Net ${rs(p.net)}'),
      if (a != 'submit') ...[
        const SizedBox(height: 10),
        TextField(controller: note, decoration: Hr.deco(a == 'reject' ? 'Reason for rejection *' : 'Review remarks', Icons.notes_rounded)),
      ],
      const SizedBox(height: 14),
      HrButton(a == 'submit' ? 'Submit' : (a == 'approve' ? 'Approve' : 'Reject'), a == 'reject' ? Icons.close_rounded : Icons.check_rounded, () {
        if (a == 'reject' && note.text.trim().isEmpty) return Hr.toast(c, 'Please enter the reason.', error: true);
        Navigator.pop(c, true);
      }),
    ]));
    if (go != true) return;
    try {
      final m = a == 'submit'
          ? await HrmsService.submitPayroll(p.payrollId, row: p)
          : await HrmsService.reviewPayroll(p.payrollId, a == 'approve', note: note.text.trim(), row: p);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  /// Record payment: screenshot upload + POST payrolls/{id}/pay
  Future<void> _pay(HrPayslip p) async {
    var date = DateTime.now();
    var mode = HrmsService.paymentModes.first;
    final ref = TextEditingController();
    final remarks = TextEditingController();
    Uint8List? shot;
    var shotName = '';
    var saving = false;
    await hrSheet(context, 'Record Salary Payment', (ctx, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrPersonHead(p.employeeName, p.employeeCode, sub: '${hrMonths[p.month - 1]} ${p.year}'),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.deep, Hr.maroon]), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Text('Amount to pay', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text(rs(p.net), style: const TextStyle(color: Hr.gold, fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: InkWell(
            onTap: () async {
              final d = await Hr.pickDate(ctx, date);
              if (d != null) set(() => date = d);
            },
            child: InputDecorator(decoration: Hr.deco('Payment date *', Icons.event_outlined), child: Text(ymd(date))),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: HrDrop(value: mode, items: HrmsService.paymentModes, onChanged: (v) => set(() => mode = v))),
      ]),
      const SizedBox(height: 10),
      TextField(controller: ref, decoration: Hr.deco('Transaction / UTR / Cheque no. *', Icons.tag_rounded)),
      const SizedBox(height: 10),
      TextField(controller: remarks, decoration: Hr.deco('Remarks', Icons.notes_rounded)),
      const SizedBox(height: 10),
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
          if (x == null) return;
          final b = await x.readAsBytes();
          if (b.length > 5 * 1024 * 1024) {
            if (ctx.mounted) Hr.toast(ctx, 'Screenshot must be under 5 MB.', error: true);
            return;
          }
          set(() {
            shot = b;
            shotName = x.name.isEmpty ? 'payment.jpg' : x.name;
          });
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: shot == null ? Hr.goldSoft : Hr.green.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: shot == null ? Hr.gold : Hr.green),
          ),
          child: Row(children: [
            if (shot != null)
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(shot!, width: 48, height: 48, fit: BoxFit.cover))
            else
              const Icon(Icons.add_photo_alternate_outlined, color: Hr.maroon, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                shot == null ? 'Add payment screenshot * (JPG / PNG / WEBP)' : shotName,
                style: TextStyle(fontWeight: FontWeight.w800, color: shot == null ? Hr.maroon : Hr.green),
              ),
            ),
            if (shot != null) const Icon(Icons.check_circle_rounded, color: Hr.green),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      HrButton(saving ? 'Saving…' : 'Confirm Payment', Icons.verified_outlined, saving
          ? null
          : () async {
              if (ref.text.trim().isEmpty) return Hr.toast(ctx, 'Please enter the transaction reference.', error: true);
              if (shot == null) return Hr.toast(ctx, 'Please add the payment screenshot.', error: true);
              set(() => saving = true);
              try {
                final m = await HrmsService.markPaid(p, date: date, mode: mode, transactionRef: ref.text.trim(), screenshot: shot!, fileName: shotName, remarks: remarks.text.trim());
                if (ctx.mounted) Navigator.pop(ctx, true);
                if (mounted) Hr.toast(context, m);
                _load();
              } catch (x) {
                set(() => saving = false);
                if (ctx.mounted) Hr.toast(ctx, Hr.err(x), error: true);
              }
            }),
    ]));
  }

  void _slip(HrPayslip p) => hrPayslipSheet(context, p);
}

/// Payslip details sheet (used by Monthly Payroll, Payslips and Payroll History)
void hrPayslipSheet(BuildContext context, HrPayslip p) => hrSheet(context, 'Payslip — ${hrMonths[p.month - 1]} ${p.year}', (c, s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
  Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.deep, Hr.maroon]), borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Adi Shakti — Salary Slip', style: TextStyle(color: Hr.gold, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text('${p.employeeName} (${p.employeeCode})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
      if (p.department.isNotEmpty || p.site.isNotEmpty) Text([p.department, p.site].where((x) => x.isNotEmpty).join('  •  '), style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
    ]),
  ),
  const SizedBox(height: 12),
  if (p.workingDays > 0) hrKv('Working days', p.workingDays.toStringAsFixed(0)),
  hrKv('Paid days', p.paidDays.toStringAsFixed(1)),
  if (p.lopDays > 0) hrKv('LOP days', p.lopDays.toStringAsFixed(1), color: Hr.red),
  hrKv('Gross salary', rs(p.gross), color: Hr.green),
  if (p.otHours > 0 || p.overtime > 0) hrKv('Overtime', '${p.otHours}h  •  ${rs(p.overtime)}', color: Hr.green),
  if (p.halfDayDed > 0) hrKv('Half-day ded.', rs(p.halfDayDed), color: Hr.red),
  if (p.absentDed > 0) hrKv('Absent / LOP ded.', rs(p.absentDed), color: Hr.red),
  if (p.otherDed > 0) hrKv('Other ded.', rs(p.otherDed), color: Hr.red),
  hrKv('Total deductions', rs(p.deductions), color: Hr.red),
  const Divider(),
  hrKv('Net payable', rs(p.net)),
  hrKv('Status', p.status, color: Hr.status(p.status)),
  if (p.remarks.isNotEmpty) hrKv('Remarks', p.remarks),
  if (p.paidOn != null) hrKv('Paid on', Hr.nice(p.paidOn)),
  if (p.paymentMode.isNotEmpty) hrKv('Payment mode', p.paymentMode),
  if (p.transactionRef.isNotEmpty) hrKv('Transaction ref.', p.transactionRef),
]));

// ═════════════════════════ PAYROLL HISTORY ═════════════════════════
class HrmsPayrollHistoryScreen extends StatefulWidget {
  const HrmsPayrollHistoryScreen({super.key});
  @override
  State<HrmsPayrollHistoryScreen> createState() => _HrmsPayrollHistoryScreenState();
}

class _HrmsPayrollHistoryScreenState extends State<HrmsPayrollHistoryScreen> {
  bool _loading = true, _demo = false;
  List<HrPayslip> _list = [];
  List<HrEmployee> _emps = [];
  List<String> _depts = [], _sites = [];
  String _emp = 'All Employees', _dept = 'All Departments', _site = 'All Sites', _month = 'All Months', _status = 'All Statuses';
  int _year = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final e = await HrmsService.employees();
      _emps = e.items;
      _depts = (await HrmsService.departments(_emps)).map((d) => d.name).toSet().toList();
      _sites = (await HrmsService.sites(_emps)).toSet().toList();
    } catch (_) {}
    _load();
  }

  /// GET payrolls ?employeeId&departmentName&siteName&month&year&status
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final emp = _emps.where((e) => '${e.name} (${e.code})' == _emp).firstOrNull;
      final r = await HrmsService.payrollRows(
        month: _month == 'All Months' ? null : hrMonths.indexOf(_month) + 1,
        year: _year,
        status: _status == 'All Statuses' ? null : _status,
        employeeId: emp?.id,
        department: _dept == 'All Departments' ? null : _dept,
        site: _site == 'All Sites' ? null : _site,
      );
      if (!mounted) return;
      setState(() {
        _list = r.items..sort((a, b) => (b.year * 12 + b.month).compareTo(a.year * 12 + a.month));
        _demo = r.demo;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _set(VoidCallback f) {
    setState(f);
    _load();
  }

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Payroll History',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      HrStatGrid([
        HrStat('Payroll Records', '${_list.length}', '$_year', Icons.history_rounded, tone: Hr.slate),
        HrStat('Total Gross', rs(_list.fold(0.0, (s, r) => s + r.gross)), '', Icons.trending_up_rounded, tone: Hr.blue),
        HrStat('Total Net', rs(_list.fold(0.0, (s, r) => s + r.net)), '', Icons.payments_outlined, tone: Hr.green),
        HrStat('Paid', '${_list.where((r) => r.status.toLowerCase() == 'paid').length}', rs(_list.where((r) => r.status.toLowerCase() == 'paid').fold(0.0, (s, r) => s + r.net)), Icons.verified_outlined, tone: Hr.teal),
      ]),
      const SizedBox(height: 12),
      HrSection(
        title: 'Payroll History',
        icon: Icons.history_rounded,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            HrDrop(value: _emp, items: ['All Employees', for (final e in _emps) '${e.name} (${e.code})'], width: 210, onChanged: (v) => _set(() => _emp = v)),
            HrDrop(value: _dept, items: ['All Departments', ..._depts], width: 170, onChanged: (v) => _set(() => _dept = v)),
            HrDrop(value: _site, items: ['All Sites', ..._sites], width: 140, onChanged: (v) => _set(() => _site = v)),
            HrDrop(value: _month, items: ['All Months', ...hrMonths], width: 130, onChanged: (v) => _set(() => _month = v)),
            HrDrop(value: '$_year', items: [for (var y = DateTime.now().year - 3; y <= DateTime.now().year + 1; y++) '$y'], width: 90, onChanged: (v) => _set(() => _year = int.parse(v))),
            HrDrop(value: _status, items: const ['All Statuses', 'Draft', 'Pending Approval', 'Approved', 'Paid', 'Rejected'], width: 160, onChanged: (v) => _set(() => _status = v)),
          ]),
          const SizedBox(height: 10),
          hrAdaptive(
            table: () => HrTable(
              columns: const ['Period', 'Employee', 'Dept / Site', 'Gross', 'Net Payable', 'Status', 'Details'],
              flex: const [2, 4, 3, 2, 2, 2, 1],
              empty: 'No payroll records for this filter.',
              rows: [
                for (final r in _list)
                  [
                    hrCell('${r.year}-${r.month.toString().padLeft(2, '0')}', mono: true),
                    hrEmpCell(r.employeeName, r.employeeCode),
                    hrCell('${r.department.isEmpty ? '—' : r.department} / ${r.site.isEmpty ? '—' : r.site}', color: Hr.slate),
                    hrCell(rs(r.gross), mono: true),
                    hrCell(rs(r.net), bold: true, mono: true),
                    Hr.statusPill(r.status),
                    hrIconAct(Icons.visibility_outlined, Hr.blue, 'Details', () => hrPayslipSheet(context, r)),
                  ],
              ],
            ),
            cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_list.isEmpty) const HrEmpty('No payroll records for this filter.'),
          for (final r in _list)
            InkWell(
              onTap: () => hrPayslipSheet(context, r),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: Hr.itemDeco(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  HrPersonHead(
                    r.employeeName,
                    r.employeeCode,
                    sub: '${r.year}-${r.month.toString().padLeft(2, '0')}  •  ${r.department.isEmpty ? '—' : r.department} / ${r.site.isEmpty ? '—' : r.site}',
                    trailing: Hr.statusPill(r.status),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: HrMoneyRow(rs(r.gross), rs(r.deductions), rs(r.net))),
                    const SizedBox(width: 6),
                    hrAct('Details', Icons.visibility_outlined, Hr.slate, () => hrPayslipSheet(context, r)),
                  ]),
                ]),
              ),
            ),
            ]),
          ),
        ]),
      ),
    ],
  );
}
