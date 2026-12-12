// HRMS: Leaves, Holidays, Overtime
import 'package:material_ui/material_ui.dart';

import 'hrms_api.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

// ═════════════════════════ LEAVES ═════════════════════════
class HrmsLeavesScreen extends StatefulWidget {
  const HrmsLeavesScreen({super.key});
  @override
  State<HrmsLeavesScreen> createState() => _HrmsLeavesScreenState();
}

class _HrmsLeavesScreenState extends State<HrmsLeavesScreen> {
  bool _loading = true, _demo = false;
  int _tab = 0;
  List<HrEmployee> _emps = [];
  List<HrLeave> _leaves = [];
  List<HrLeaveBalance> _bal = [];
  List<HrLeaveType> _types = [];
  String _emp = 'All Employees', _type = 'All Leave Types', _status = 'All Statuses';
  DateTime? _from, _to;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await Future.wait<HrResult>([HrmsService.employees(), HrmsService.leaves(), HrmsService.leaveBalances(), HrmsService.leaveTypes()]);
      if (!mounted) return;
      setState(() {
        _emps = r[0].items.cast();
        _leaves = r[1].items.cast<HrLeave>()..sort((a, b) => (b.appliedOn ?? b.from).compareTo(a.appliedOn ?? a.from));
        _bal = r[2].items.cast();
        _types = r[3].items.cast();
        _demo = r.any((x) => x.demo);
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<HrLeave> get _shown => _leaves.where((l) {
    if (_emp != 'All Employees' && '${l.employeeName} (${l.employeeCode})' != _emp) return false;
    if (_type != 'All Leave Types' && l.leaveType != _type) return false;
    if (_status != 'All Statuses' && l.status.toLowerCase() != _status.toLowerCase()) return false;
    if (_from != null && l.to.isBefore(_from!)) return false;
    if (_to != null && l.from.isAfter(_to!)) return false;
    return true;
  }).toList();

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Leaves',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      HrStatGrid([
        HrStat('Pending Applications', '${_leaves.where((l) => l.status.toLowerCase() == 'pending').length}', '', Icons.schedule_rounded, color: Hr.slate),
        HrStat('Approved Leaves', '${_leaves.where((l) => l.status.toLowerCase() == 'approved').length}', '', Icons.check_circle_outline, color: Hr.green),
        HrStat('Leave Types', '${_types.length}', '', Icons.tune_rounded, color: Hr.blue),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: Hr.card(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: HrTabs(tabs: ['Applications (${_leaves.length})', 'Balances (${_bal.length})', 'Leave Types (${_types.length})'], index: _tab, onChanged: (i) => setState(() => _tab = i))),
          ]),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
              if (_tab == 0) HrButton('Apply Leave', Icons.add_rounded, _apply),
              if (_tab == 1) ...[
                OutlinedButton.icon(onPressed: _accrue, icon: const Icon(Icons.autorenew_rounded, size: 18), label: const Text('Run Monthly Accrual')),
                HrButton('Set Balance', Icons.tune_rounded, _setBalance),
              ],
              if (_tab == 2) HrButton('Add Leave Type', Icons.add_rounded, () => _editType(null)),
            ]),
          ),
          if (_tab == 0) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              HrDrop(value: _emp, items: ['All Employees', for (final e in _emps) '${e.name} (${e.code})'], width: 190, onChanged: (v) => setState(() => _emp = v)),
              HrDrop(value: _type, items: ['All Leave Types', for (final t in _types) t.name], width: 150, onChanged: (v) => setState(() => _type = v)),
              HrDrop(value: _status, items: const ['All Statuses', 'Pending', 'Approved', 'Rejected', 'Cancelled'], width: 130, onChanged: (v) => setState(() => _status = v)),
              _dateBtn(_from, 'From', (d) => setState(() => _from = d)),
              _dateBtn(_to, 'To', (d) => setState(() => _to = d)),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      if (_tab == 0) ...(_shown.isEmpty ? [const HrSection(title: 'Applications', child: HrEmpty('No leave applications.'))] : _shown.map(_leaveCard)),
      if (_tab == 1)
        HrSection(
          title: 'Leave Balances',
          child: _bal.isEmpty
              ? const HrEmpty('No balances found.')
              : Column(children: [
            for (final b in _bal)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Hr.line))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${b.employeeName} (${b.employeeCode})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                      Text(b.leaveType, style: const TextStyle(fontSize: 11, color: Hr.slate)),
                    ]),
                  ),
                  Hr.pill('Used ${_n(b.used)}/${_n(b.total)}', Hr.slate),
                  const SizedBox(width: 6),
                  Hr.pill('Left ${_n(b.left)}', b.left > 0 ? Hr.green : Hr.red),
                ]),
              ),
          ]),
        ),
      if (_tab == 2)
        HrSection(
          title: 'Leave Types',
          child: _types.isEmpty
              ? const HrEmpty('No leave types.')
              : Column(children: [
            for (final t in _types)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${t.code.isEmpty ? '' : '${t.code} • '}${_n(t.yearly)} days / year'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Hr.pill(t.paid ? 'Paid' : 'Unpaid', t.paid ? Hr.green : Hr.slate),
                  IconButton(tooltip: 'Edit', onPressed: () => _editType(t), icon: const Icon(Icons.edit_outlined, size: 18, color: Hr.blue)),
                ]),
              ),
          ]),
        ),
    ],
  );

  static String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Widget _dateBtn(DateTime? d, String hint, ValueChanged<DateTime?> set) => InkWell(
    onTap: () async => set(await Hr.pickDate(context, d)),
    onLongPress: () => set(null),
    child: Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(d == null ? hint : Hr.nice(d), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        const SizedBox(width: 6),
        const Icon(Icons.calendar_today_outlined, size: 15),
      ]),
    ),
  );

  Widget _leaveCard(HrLeave l) {
    final st = l.status.toLowerCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: Hr.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: l.employeeName, style: const TextStyle(fontWeight: FontWeight.w900, color: Hr.ink)),
              TextSpan(text: '  (${l.employeeCode})', style: const TextStyle(fontSize: 11, color: Hr.blue)),
            ])),
          ),
          Hr.statusPill(l.status),
        ]),
        if (l.department.isNotEmpty) Text(l.department, style: const TextStyle(fontSize: 11, color: Hr.slate)),
        const SizedBox(height: 6),
        hrKv('Type / Balance', '${l.leaveType}  (Bal: ${_n(l.balance)})', color: Hr.blue),
        hrKv('Dates', '${Hr.date(l.from)} → ${Hr.date(l.to)}  •  ${l.days} day(s)'),
        hrKv('Reason', l.reason),
        if (l.remarks.isNotEmpty) hrKv('Remarks', l.remarks),
        hrKv('Applied / Reviewed', '${Hr.nice(l.appliedOn)}${l.reviewedBy.isEmpty ? '' : '  •  ${l.reviewedBy} ${Hr.nice(l.reviewedOn)}'}'),
        if (st == 'pending' || st == 'approved')
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (st == 'pending') ...[
              TextButton.icon(onPressed: () => _act(l, 'approve'), icon: const Icon(Icons.check_rounded, color: Hr.green, size: 18), label: const Text('Approve', style: TextStyle(color: Hr.green))),
              TextButton.icon(onPressed: () => _act(l, 'reject'), icon: const Icon(Icons.close_rounded, color: Hr.red, size: 18), label: const Text('Reject', style: TextStyle(color: Hr.red))),
            ],
            if (st == 'approved') ...[
              TextButton(onPressed: () => _act(l, 'cancel-request'), child: const Text('Req Cancel')),
              TextButton.icon(onPressed: () => _act(l, 'cancel'), icon: const Icon(Icons.block_rounded, size: 18, color: Hr.red), label: const Text('Cancel', style: TextStyle(color: Hr.red))),
            ],
          ]),
      ]),
    );
  }

  Future<void> _act(HrLeave l, String a) async {
    final note = TextEditingController();
    final title = switch (a) { 'approve' => 'Approve leave?', 'reject' => 'Reject leave?', 'cancel-request' => 'Request cancellation?', _ => 'Cancel leave?' };
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${l.employeeName} • ${l.leaveType} • ${Hr.date(l.from)} → ${Hr.date(l.to)}'),
          const SizedBox(height: 10),
          TextField(controller: note, maxLines: 2, decoration: Hr.deco(a == 'approve' || a == 'reject' ? 'Remarks (optional)' : 'Reason (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Back')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: a == 'approve' ? Hr.green : Hr.maroon), onPressed: () => Navigator.pop(c, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final m = await HrmsService.leaveAction(l, a, note: note.text.trim());
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _accrue() async {
    if (!await Hr.confirm(context, 'Run monthly accrual?', 'Leave balances of all employees will be credited for this month.')) return;
    try {
      final m = await HrmsService.accrueLeaves();
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _setBalance() async {
    if (_emps.isEmpty || _types.isEmpty) return Hr.toast(context, 'Employees and leave types are needed first.', error: true);
    var emp = _emps.first;
    var type = _types.first;
    var year = DateTime.now().year;
    final days = TextEditingController(text: _n(type.yearly));
    await hrSheet(context, 'Set Leave Balance', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: HrDrop(value: type.name, items: [for (final t in _types) t.name], onChanged: (v) => set(() => type = _types.firstWhere((t) => t.name == v)))),
        const SizedBox(width: 8),
        HrDrop(value: '$year', items: [for (var y = DateTime.now().year - 1; y <= DateTime.now().year + 1; y++) '$y'], width: 90, onChanged: (v) => set(() => year = int.parse(v))),
      ]),
      const SizedBox(height: 10),
      TextField(controller: days, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: Hr.deco('Allotted days *', Icons.event_available_outlined)),
      const SizedBox(height: 14),
      HrButton('Save Balance', Icons.save_outlined, () async {
        final d = double.tryParse(days.text.trim());
        if (d == null || d < 0) return Hr.toast(c, 'Please enter valid days.', error: true);
        try {
          final m = await HrmsService.upsertLeaveBalance(emp: emp, type: type, year: year, allotted: d);
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }

  Future<void> _apply() async {
    if (_emps.isEmpty) return Hr.toast(context, 'No employees found.', error: true);
    var emp = _emps.first;
    if (_types.isEmpty) return Hr.toast(context, 'Please add a leave type first.', error: true);
    var type = _types.first;
    var from = DateTime.now(), to = DateTime.now();
    final reason = TextEditingController();
    var busy = false;
    await hrSheet(context, 'Apply Leave', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      HrDrop(value: type.name, items: [for (final t in _types) t.name], width: double.infinity, onChanged: (v) => set(() => type = _types.firstWhere((t) => t.name == v))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final d = await Hr.pickDate(c, from);
              if (d != null) {
                set(() {
                  from = d;
                  if (to.isBefore(d)) to = d;
                });
              }
            },
            child: Text('From: ${Hr.nice(from)}'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final d = await Hr.pickDate(c, to);
              if (d != null) set(() => to = d.isBefore(from) ? from : d);
            },
            child: Text('To: ${Hr.nice(to)}'),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      TextField(controller: reason, maxLines: 2, decoration: Hr.deco('Reason *', Icons.notes_rounded)),
      const SizedBox(height: 14),
      HrButton(busy ? 'Saving…' : 'Apply Leave', Icons.send_rounded, busy
          ? null
          : () async {
        if (reason.text.trim().isEmpty) return Hr.toast(c, 'Please enter a reason.', error: true);
        set(() => busy = true);
        try {
          final m = await HrmsService.applyLeave(emp: emp, type: type, from: from, to: to, reason: reason.text.trim());
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          set(() => busy = false);
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }

  Future<void> _editType(HrLeaveType? old) async {
    final name = TextEditingController(text: old?.name ?? ''), code = TextEditingController(text: old?.code ?? ''), days = TextEditingController(text: old == null ? '12' : _n(old.yearly));
    var paid = old?.paid ?? true;
    await hrSheet(context, old == null ? 'Add Leave Type' : 'Edit Leave Type', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: name, decoration: Hr.deco('Name * (e.g. Casual Leave)')),
      const SizedBox(height: 10),
      TextField(controller: code, decoration: Hr.deco('Short code (e.g. CL)')),
      const SizedBox(height: 10),
      TextField(controller: days, keyboardType: TextInputType.number, decoration: Hr.deco('Days per year')),
      SwitchListTile(value: paid, onChanged: (v) => set(() => paid = v), title: const Text('Paid leave'), contentPadding: EdgeInsets.zero),
      HrButton('Save', Icons.save_outlined, () async {
        if (name.text.trim().isEmpty) return Hr.toast(c, 'Please enter a name.', error: true);
        try {
          final m = await HrmsService.saveLeaveType(HrLeaveType(id: old?.id ?? '', name: name.text.trim(), code: code.text.trim(), yearly: double.tryParse(days.text) ?? 0, paid: paid));
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }
}

// ═════════════════════════ HOLIDAYS ═════════════════════════
class HrmsHolidaysScreen extends StatefulWidget {
  const HrmsHolidaysScreen({super.key});
  @override
  State<HrmsHolidaysScreen> createState() => _HrmsHolidaysScreenState();
}

class _HrmsHolidaysScreenState extends State<HrmsHolidaysScreen> {
  bool _loading = true, _demo = false;
  int _tab = 0, _year = DateTime.now().year, _calMonth = DateTime.now().month;
  List<HrHoliday> _list = [];
  List<String> _sites = [];
  String _site = 'All Sites + Common';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.holidays(_year);
      final e = await HrmsService.employees();
      final s = await HrmsService.sites(e.items);
      if (!mounted) return;
      setState(() {
        _list = r.items..sort((a, b) => a.date.compareTo(b.date));
        _demo = r.demo;
        _sites = s;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<HrHoliday> get _shown => _list.where((h) => _site == 'All Sites + Common' || h.site == _site || h.site == 'Common').toList();

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Holidays',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: Hr.card(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          HrTabs(tabs: const ['Holiday List', 'Calendar View'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            HrDrop(value: '$_year', items: [for (var y = DateTime.now().year - 2; y <= DateTime.now().year + 2; y++) '$y'], width: 90, onChanged: (v) {
              _year = int.parse(v);
              _load();
            }),
            HrDrop(value: _site, items: ['All Sites + Common', 'Common', ..._sites], width: 170, onChanged: (v) => setState(() => _site = v)),
            HrButton('Add Holiday', Icons.add_rounded, _add),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      if (_tab == 0)
        HrSection(
          title: 'Holidays $_year',
          child: _shown.isEmpty
              ? const Center(child: HrEmpty('No holidays configured for this filter.'))
              : Column(children: [
            for (final h in _shown)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Hr.line))),
                child: Row(children: [
                  Container(
                    width: 48,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(color: Hr.purple.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                    child: Column(children: [
                      Text('${h.date.day}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Hr.purple)),
                      Text(hrMonths[h.date.month - 1].substring(0, 3), style: const TextStyle(fontSize: 10, color: Hr.purple, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.name, style: const TextStyle(fontWeight: FontWeight.w900, color: Hr.ink)),
                      Text('${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][h.date.weekday - 1]} • ${h.type} • ${h.site}', style: const TextStyle(fontSize: 11, color: Hr.slate)),
                    ]),
                  ),
                  IconButton(onPressed: () => _delete(h), icon: const Icon(Icons.delete_outline_rounded, color: Hr.red, size: 20)),
                ]),
              ),
          ]),
        )
      else
        _calendar(),
    ],
  );

  Widget _calendar() {
    final first = DateTime(_year, _calMonth, 1);
    final days = DateTime(_year, _calMonth + 1, 0).day;
    final lead = first.weekday % 7; // Sunday first
    final hol = {for (final h in _shown.where((h) => h.date.month == _calMonth)) h.date.day: h};
    return HrSection(
      title: '${hrMonths[_calMonth - 1]} $_year',
      child: Column(children: [
        Row(children: [
          IconButton(onPressed: _calMonth == 1 ? null : () => setState(() => _calMonth--), icon: const Icon(Icons.chevron_left_rounded)),
          const Spacer(),
          IconButton(onPressed: _calMonth == 12 ? null : () => setState(() => _calMonth++), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.9,
          children: [
            for (final d in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
              Center(child: Text(d, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: d == 'Sun' ? Hr.red : Hr.slate))),
            for (var i = 0; i < lead; i++) const SizedBox(),
            for (var d = 1; d <= days; d++)
              Tooltip(
                message: hol[d]?.name ?? '',
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: hol[d] != null ? Hr.purple.withValues(alpha: 0.12) : null,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: hol[d] != null ? Hr.purple.withValues(alpha: 0.4) : Hr.line),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$d', style: TextStyle(fontWeight: FontWeight.w800, color: hol[d] != null ? Hr.purple : Hr.ink)),
                    if (hol[d] != null) const Text('HL', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Hr.purple)),
                  ]),
                ),
              ),
          ],
        ),
      ]),
    );
  }

  Future<void> _delete(HrHoliday h) async {
    if (!await Hr.confirm(context, 'Delete holiday?', '${h.name} on ${Hr.nice(h.date)} will be removed.', ok: 'Delete')) return;
    try {
      final m = await HrmsService.deleteHoliday(h);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _add() async {
    final name = TextEditingController();
    var date = DateTime(_year, DateTime.now().month, DateTime.now().day);
    var site = 'Common', type = 'Public';
    await hrSheet(context, 'Add Holiday', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: name, decoration: Hr.deco('Holiday name *', Icons.celebration_outlined)),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        icon: const Icon(Icons.event_outlined),
        label: Text('Date: ${Hr.nice(date)}'),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: HrDrop(value: site, items: ['Common', ..._sites], onChanged: (v) => set(() => site = v))),
        const SizedBox(width: 8),
        Expanded(child: HrDrop(value: type, items: const ['Public', 'Restricted', 'Company'], onChanged: (v) => set(() => type = v))),
      ]),
      const SizedBox(height: 14),
      HrButton('Save Holiday', Icons.save_outlined, () async {
        if (name.text.trim().isEmpty) return Hr.toast(c, 'Please enter the holiday name.', error: true);
        try {
          final m = await HrmsService.addHoliday(name.text.trim(), date, site, type);
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }
}

// ═════════════════════════ OVERTIME ═════════════════════════
class HrmsOvertimeScreen extends StatefulWidget {
  const HrmsOvertimeScreen({super.key});
  @override
  State<HrmsOvertimeScreen> createState() => _HrmsOvertimeScreenState();
}

class _HrmsOvertimeScreenState extends State<HrmsOvertimeScreen> {
  bool _loading = true, _demo = false;
  List<HrOvertime> _list = [];
  List<HrEmployee> _emps = [];
  String _status = 'All Statuses';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.overtime();
      final e = await HrmsService.employees();
      if (!mounted) return;
      setState(() {
        _list = r.items..sort((a, b) => b.date.compareTo(a.date));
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
    final shown = _list.where((o) => _status == 'All Statuses' || o.status.toLowerCase() == _status.toLowerCase()).toList();
    final approved = _list.where((o) => o.status.toLowerCase() == 'approved');
    return HrmsScaffold(
      page: 'Overtime',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Pending', '${_list.where((o) => o.status.toLowerCase() == 'pending').length}', '', Icons.hourglass_empty_rounded, color: Hr.amber),
          HrStat('Approved Hours', approved.fold<double>(0, (s, o) => s + o.hours).toStringAsFixed(1), '', Icons.more_time_rounded, color: Hr.green),
          HrStat('Approved Amount', rs(approved.fold<double>(0, (s, o) => s + o.amount)), '', Icons.currency_rupee_rounded, color: Hr.blue),
        ]),
        const SizedBox(height: 12),
        HrSection(
          title: 'Overtime Requests',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              HrDrop(value: _status, items: const ['All Statuses', 'Pending', 'Approved', 'Rejected'], width: 140, onChanged: (v) => setState(() => _status = v)),
              HrButton('Add Overtime', Icons.add_rounded, _add),
            ]),
            const SizedBox(height: 10),
            if (shown.isEmpty) const HrEmpty('No overtime requests.'),
            for (final o in shown)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFAFBFD), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${o.employeeName} (${o.employeeCode})', style: const TextStyle(fontWeight: FontWeight.w900))),
                    Hr.statusPill(o.status),
                  ]),
                  const SizedBox(height: 4),
                  Text('${Hr.date(o.date)} • ${o.hours}h • ${rs(o.amount)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  if (o.reason.isNotEmpty) Text(o.reason, style: const TextStyle(fontSize: 11.5, color: Hr.slate)),
                  if (o.status.toLowerCase() == 'pending')
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: () => _act(o, true), child: const Text('Approve', style: TextStyle(color: Hr.green))),
                      TextButton(onPressed: () => _act(o, false), child: const Text('Reject', style: TextStyle(color: Hr.red))),
                    ]),
                ]),
              ),
          ]),
        ),
      ],
    );
  }

  Future<void> _act(HrOvertime o, bool ok) async {
    try {
      final m = await HrmsService.overtimeAction(o, ok);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _add() async {
    if (_emps.isEmpty) return Hr.toast(context, 'No employees found.', error: true);
    var emp = _emps.first;
    var date = DateTime.now();
    final hrs = TextEditingController(text: '2'), reason = TextEditingController();
    await hrSheet(context, 'Add Overtime', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        icon: const Icon(Icons.event_outlined),
        label: Text('Date: ${Hr.nice(date)}'),
      ),
      const SizedBox(height: 10),
      TextField(controller: hrs, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: Hr.deco('Hours *', Icons.timer_outlined)),
      const SizedBox(height: 10),
      TextField(controller: reason, decoration: Hr.deco('Reason', Icons.notes_rounded)),
      const SizedBox(height: 14),
      HrButton('Save', Icons.save_outlined, () async {
        final h = double.tryParse(hrs.text.trim()) ?? 0;
        if (h <= 0) return Hr.toast(c, 'Please enter valid hours.', error: true);
        try {
          final m = await HrmsService.addOvertime(emp, date, h, reason.text.trim());
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }
}
