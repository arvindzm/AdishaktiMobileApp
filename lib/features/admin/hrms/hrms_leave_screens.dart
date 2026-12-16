// HRMS: Leaves, Holidays, Overtime
import '../../shared/presentation/notifications_screen.dart' show NotificationStore;
import 'package:material_ui/material_ui.dart';

import 'hrms_api.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

// ═════════════════════════ LEAVES ═════════════════════════
class HrmsLeavesScreen extends StatefulWidget {
  const HrmsLeavesScreen({super.key, this.focusId = ''});
  /// leave id opened from a notification: shown first and highlighted
  final String focusId;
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
        _leaves = r[1].items.cast<HrLeave>()
          ..sort((a, b) {
            if (widget.focusId.isNotEmpty) {
              if (a.id == widget.focusId) return -1;
              if (b.id == widget.focusId) return 1;
            }
            return (b.appliedOn ?? b.from).compareTo(a.appliedOn ?? a.from);
          });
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
        HrStat('Pending Applications', '${_leaves.where((l) => l.status.toLowerCase() == 'pending').length}', '', Icons.schedule_rounded, tone: Hr.slate),
        HrStat('Approved Leaves', '${_leaves.where((l) => l.status.toLowerCase() == 'approved').length}', '', Icons.check_circle_outline, tone: Hr.green),
        HrStat('Leave Types', '${_types.length}', '', Icons.tune_rounded, tone: Hr.blue),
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
    final focus = widget.focusId.isNotEmpty && l.id == widget.focusId;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: focus ? Hr.card().copyWith(border: Border.all(color: Hr.gold, width: 2)) : Hr.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        HrPersonHead(l.employeeName, l.employeeCode, sub: l.department, trailing: Hr.statusPill(l.status)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.goldSoft, Colors.white]), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.gold.withValues(alpha: 0.35))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.leaveType.isEmpty ? 'Leave' : l.leaveType, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Hr.maroon)),
                const SizedBox(height: 3),
                Hr.meta(Icons.date_range_rounded, '${Hr.nice(l.from)}  →  ${Hr.nice(l.to)}'),
                const SizedBox(height: 2),
                Text('Balance: ${_n(l.balance)}', style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w700)),
              ]),
            ),
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(gradient: Hr.heroGradient, borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                Text('${l.days}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                Text(l.days == 1 ? 'DAY' : 'DAYS', style: const TextStyle(fontSize: 8.5, letterSpacing: 0.8, fontWeight: FontWeight.w900, color: Hr.gold)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        hrKv('Reason', l.reason),
        if (l.remarks.isNotEmpty) hrKv('Remarks', l.remarks),
        hrKv('Applied / Reviewed', '${Hr.nice(l.appliedOn)}${l.reviewedBy.isEmpty ? '' : '  •  ${l.reviewedBy} ${Hr.nice(l.reviewedOn)}'}'),
        if (st == 'pending' || st == 'approved')
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (st == 'pending') ...[
              hrAct('Reject', Icons.close_rounded, Hr.red, () => _act(l, 'reject')),
              hrAct('Approve', Icons.check_rounded, Hr.green, () => _act(l, 'approve'), solid: true),
            ],
            if (st == 'approved') ...[
              hrAct('Request Cancel', Icons.undo_rounded, Hr.amber, () => _act(l, 'cancel-request')),
              hrAct('Cancel', Icons.block_rounded, Hr.red, () => _act(l, 'cancel')),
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
      NotificationStore.load(force: true); // update the bell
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

  List<HrHoliday> get _shown => _list.where((h) => _site == 'All Sites + Common' || h.site == _site || (_site != 'Common' && h.site == 'Common')).toList();
  List<HrHoliday> get _activeShown => _shown.where((h) => h.active).toList();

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
            HrButton('Add Holiday', Icons.add_rounded, () => _edit(null)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      if (_tab == 0)
        HrSection(
          title: 'Holidays $_year',
          icon: Icons.celebration_outlined,
          child: hrAdaptive(
            table: () => HrTable(
              columns: const ['Date', 'Holiday Name', 'Applicable Site', 'Description', 'Status', 'Actions'],
              flex: const [2, 3, 3, 3, 2, 2],
              empty: 'No holidays configured for this filter.',
              rows: [
                for (final h in _shown)
                  [
                    hrCell(ymd(h.date), mono: true),
                    hrCell(h.name, bold: true, color: h.active ? Hr.ink : Hr.slate),
                    hrCell(h.site == 'Common' ? 'All Sites (Common)' : h.site, color: Hr.slate),
                    hrCell(h.type, color: Hr.slate),
                    Hr.statusPill(h.active ? 'Active' : 'Inactive'),
                    Wrap(spacing: 2, children: [
                      hrIconAct(Icons.edit_outlined, Hr.blue, 'Edit', () => _edit(h)),
                      if (h.active) hrIconAct(Icons.event_busy_outlined, Hr.red, 'Disable', () => _delete(h)),
                    ]),
                  ],
              ],
            ),
            cards: () => _shown.isEmpty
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
                    decoration: BoxDecoration(gradient: Hr.heroGradient, borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.gold.withValues(alpha: 0.6))),
                    child: Column(children: [
                      Text('${h.date.day}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                      Text(hrMonths[h.date.month - 1].substring(0, 3).toUpperCase(), style: const TextStyle(fontSize: 9, letterSpacing: 0.8, color: Hr.gold, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.name, style: TextStyle(fontWeight: FontWeight.w900, color: h.active ? Hr.ink : Hr.slate)),
                      const SizedBox(height: 2),
                      Text(
                        '${ymd(h.date)} • ${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][h.date.weekday - 1]} • ${h.site == 'Common' ? 'All Sites (Common)' : h.site}',
                        style: const TextStyle(fontSize: 11, color: Hr.slate),
                      ),
                      if (h.type.isNotEmpty) Text(h.type, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Hr.slate, fontStyle: FontStyle.italic)),
                      const SizedBox(height: 4),
                      Hr.statusPill(h.active ? 'Active' : 'Inactive'),
                    ]),
                  ),
                  IconButton(tooltip: 'Edit', onPressed: () => _edit(h), icon: const Icon(Icons.edit_outlined, color: Hr.blue, size: 20)),
                  if (h.active) IconButton(tooltip: 'Deactivate', onPressed: () => _delete(h), icon: const Icon(Icons.event_busy_outlined, color: Hr.red, size: 20)),
                ]),
              ),
          ]),
          ),
        )
      else
        _calendar(),
    ],
  );

  Widget _calendar() {
    final first = DateTime(_year, _calMonth, 1);
    final days = DateTime(_year, _calMonth + 1, 0).day;
    final lead = first.weekday % 7; // Sunday first
    final hol = {for (final h in _activeShown.where((h) => h.date.month == _calMonth)) h.date.day: h};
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
    if (!await Hr.confirm(context, 'Deactivate holiday?', '${h.name} on ${Hr.nice(h.date)} will be marked inactive.', ok: 'Deactivate')) return;
    try {
      final m = await HrmsService.deleteHoliday(h);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  /// Add: POST holidays · Edit: PUT holidays/{id} (HolidayRequest {name, date, siteId, description, isActive})
  Future<void> _edit(HrHoliday? old) async {
    final name = TextEditingController(text: old?.name ?? '');
    final desc = TextEditingController(text: old?.type ?? '');
    var date = old?.date ?? DateTime(_year, DateTime.now().month, DateTime.now().day);
    var site = old == null || !['Common', ..._sites].contains(old.site) ? 'Common' : old.site;
    var active = old?.active ?? true;
    await hrSheet(context, old == null ? 'Add Holiday' : 'Edit Holiday', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: name, decoration: Hr.deco('Holiday name *', Icons.celebration_outlined)),
      const SizedBox(height: 10),
      InkWell(
        onTap: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        child: InputDecorator(decoration: Hr.deco('Date *', Icons.event_outlined), child: Text('${ymd(date)}  (${Hr.nice(date)})')),
      ),
      const SizedBox(height: 10),
      const Text('Applicable site', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Hr.slate)),
      const SizedBox(height: 4),
      HrDrop(value: site, items: ['Common', ..._sites], width: double.infinity, onChanged: (v) => set(() => site = v)),
      const SizedBox(height: 10),
      TextField(controller: desc, maxLines: 2, decoration: Hr.deco('Description', Icons.notes_rounded)),
      if (old != null) ...[
        const SizedBox(height: 6),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: active, onChanged: (v) => set(() => active = v), title: const Text('Active', style: TextStyle(fontWeight: FontWeight.w800))),
      ],
      const SizedBox(height: 14),
      HrButton('Save Holiday', Icons.save_outlined, () async {
        if (name.text.trim().isEmpty) return Hr.toast(c, 'Please enter the holiday name.', error: true);
        try {
          final m = old == null
              ? await HrmsService.addHoliday(name.text.trim(), date, site, desc.text.trim())
              : await HrmsService.updateHoliday(old, name.text.trim(), date, site, desc.text.trim(), active);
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
  int _tab = 0;
  List<HrOvertime> _list = [];
  List<HrEmployee> _emps = [];
  String _status = 'All Statuses', _emp = 'All Employees';
  DateTime? _from, _to;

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

  bool _is(HrOvertime o, String s) => o.status.toLowerCase() == s;
  double _apprH(HrOvertime o) => o.approvedHours > 0 ? o.approvedHours : (_is(o, 'approved') ? o.hours : 0);

  List<HrOvertime> get _shown => _list.where((o) {
    if (_status != 'All Statuses' && o.status.toLowerCase() != _status.toLowerCase()) return false;
    if (_emp != 'All Employees' && '${o.employeeName} (${o.employeeCode})' != _emp) return false;
    final d = DateTime(o.date.year, o.date.month, o.date.day);
    if (_from != null && d.isBefore(_from!)) return false;
    if (_to != null && d.isAfter(_to!)) return false;
    return true;
  }).toList();

  Widget _dateChip(String label, DateTime? v, ValueChanged<DateTime?> on) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () async {
      final d = await Hr.pickDate(context, v);
      on(d);
    },
    child: Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: const Color(0xFFFFFCF7), borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.event_outlined, size: 16, color: Hr.maroon),
        const SizedBox(width: 6),
        Text(v == null ? label : ymd(v), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: v == null ? Hr.slate : Hr.ink)),
        if (v != null) ...[
          const SizedBox(width: 4),
          InkWell(onTap: () => on(null), child: const Icon(Icons.close_rounded, size: 15, color: Hr.slate)),
        ],
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return HrmsScaffold(
      page: 'Overtime',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Pending Requests', '${_list.where((o) => _is(o, 'pending')).length}', '', Icons.hourglass_empty_rounded, tone: Hr.amber),
          HrStat('Approved Requests', '${_list.where((o) => _is(o, 'approved')).length}', '', Icons.check_circle_outline, tone: Hr.green),
          HrStat('Requested Hours', '${_list.fold<double>(0, (s, o) => s + o.hours).toStringAsFixed(1)}h', '', Icons.schedule_rounded, tone: Hr.blue),
          HrStat('Approved Hours', '${_list.fold<double>(0, (s, o) => s + _apprH(o)).toStringAsFixed(1)}h', rs(_list.where((o) => _is(o, 'approved')).fold<double>(0, (s, o) => s + o.amount)), Icons.more_time_rounded, tone: Hr.teal),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: Hr.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: HrTabs(tabs: ['Overtime Requests (${_list.length})', 'Employee Summary'], index: _tab, onChanged: (i) => setState(() => _tab = i))),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              HrDrop(value: _emp, items: ['All Employees', for (final e in _emps) '${e.name} (${e.code})'], width: 200, onChanged: (v) => setState(() => _emp = v)),
              HrDrop(value: _status, items: const ['All Statuses', 'Pending', 'Approved', 'Rejected'], width: 130, onChanged: (v) => setState(() => _status = v)),
              _dateChip('From date', _from, (d) => setState(() => _from = d)),
              _dateChip('To date', _to, (d) => setState(() => _to = d)),
              HrButton('Apply Overtime', Icons.add_rounded, _add),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (_tab == 0)
          HrSection(
            title: 'Overtime Requests (${shown.length})',
            icon: Icons.more_time_rounded,
            child: hrAdaptive(
              table: () => HrTable(
                columns: const ['Employee', 'Work Date', 'Requested', 'Calculated', 'Approved', 'Amount', 'Reason', 'Status', 'Actions'],
                flex: const [4, 2, 2, 2, 2, 2, 3, 2, 2],
                empty: 'No overtime requests found.',
                rows: [
                  for (final o in shown)
                    [
                      hrEmpCell(o.employeeName, o.employeeCode),
                      hrCell(ymd(o.date), mono: true),
                      hrCell('${o.hours}h', mono: true),
                      hrCell(o.calculatedHours > 0 ? '${o.calculatedHours}h' : '—', mono: true),
                      hrCell(_apprH(o) > 0 ? '${_apprH(o)}h' : '—', color: Hr.green, mono: true),
                      hrCell(o.amount > 0 ? rs(o.amount) : '—', mono: true),
                      hrCell(o.reason, color: Hr.slate),
                      Hr.statusPill(o.status),
                      _is(o, 'pending')
                          ? Wrap(spacing: 2, children: [
                              hrIconAct(Icons.check_rounded, Hr.green, 'Approve', () => _review(o, true)),
                              hrIconAct(Icons.close_rounded, Hr.red, 'Reject', () => _review(o, false)),
                            ])
                          : const SizedBox(),
                    ],
                ],
              ),
              cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (shown.isEmpty) const HrEmpty('No overtime requests found.'),
                for (final o in shown) _card(o),
              ]),
            ),
          )
        else
          _summary(shown),
      ],
    );
  }

  Widget _card(HrOvertime o) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: Hr.itemDeco(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      HrPersonHead(o.employeeName, o.employeeCode, sub: '${ymd(o.date)} • ${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][o.date.weekday - 1]}', trailing: Hr.statusPill(o.status)),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        Hr.pill('Requested ${o.hours}h', Hr.maroon),
        if (o.calculatedHours > 0) Hr.pill('Calculated ${o.calculatedHours}h', Hr.blue),
        if (_apprH(o) > 0) Hr.pill('Approved ${_apprH(o)}h', Hr.green),
        if (o.amount > 0) Hr.pill(rs(o.amount), Hr.green),
      ]),
      if (o.reason.isNotEmpty) ...[const SizedBox(height: 8), Hr.meta(Icons.notes_rounded, o.reason, lines: 2)],
      if (o.reviewRemarks.isNotEmpty) ...[const SizedBox(height: 4), Hr.meta(Icons.rate_review_outlined, o.reviewRemarks, lines: 2)],
      if (_is(o, 'pending')) ...[
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          hrAct('Reject', Icons.close_rounded, Hr.red, () => _review(o, false)),
          hrAct('Approve', Icons.check_rounded, Hr.green, () => _review(o, true), solid: true),
        ]),
      ],
    ]),
  );

  Widget _summary(List<HrOvertime> list) {
    final m = <String, List<HrOvertime>>{};
    for (final o in list) {
      m.putIfAbsent('${o.employeeName}|${o.employeeCode}', () => []).add(o);
    }
    return HrSection(
      title: 'Employee Summary',
      icon: Icons.groups_outlined,
      child: hrAdaptive(
        table: () => HrTable(
          columns: const ['Employee', 'Requests', 'Pending', 'Requested Hours', 'Approved Hours', 'Approved Amount'],
          flex: const [4, 2, 2, 2, 2, 2],
          empty: 'No overtime data for this filter.',
          rows: [
            for (final e in m.entries)
              [
                hrEmpCell(e.key.split('|').first, e.key.split('|').last),
                hrCell('${e.value.length}', mono: true),
                hrCell('${e.value.where((o) => _is(o, 'pending')).length}', color: Hr.amber, mono: true),
                hrCell('${e.value.fold<double>(0, (s, o) => s + o.hours).toStringAsFixed(1)}h', mono: true),
                hrCell('${e.value.fold<double>(0, (s, o) => s + _apprH(o)).toStringAsFixed(1)}h', color: Hr.green, mono: true),
                hrCell(rs(e.value.where((o) => _is(o, 'approved')).fold<double>(0, (s, o) => s + o.amount)), bold: true, mono: true),
              ],
          ],
        ),
        cards: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (m.isEmpty) const HrEmpty('No overtime data for this filter.'),
        for (final e in m.entries)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: Hr.itemDeco(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              HrPersonHead(e.key.split('|').first, e.key.split('|').last, sub: '${e.value.length} requests'),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                Hr.pill('Pending ${e.value.where((o) => _is(o, 'pending')).length}', Hr.amber),
                Hr.pill('Requested ${e.value.fold<double>(0, (s, o) => s + o.hours).toStringAsFixed(1)}h', Hr.maroon),
                Hr.pill('Approved ${e.value.fold<double>(0, (s, o) => s + _apprH(o)).toStringAsFixed(1)}h', Hr.green),
                Hr.pill(rs(e.value.where((o) => _is(o, 'approved')).fold<double>(0, (s, o) => s + o.amount)), Hr.blue),
              ]),
            ]),
          ),
      ]),
      ),
    );
  }

  /// PUT overtime/{id}/review {decision, approvedHours, reviewRemarks}
  Future<void> _review(HrOvertime o, bool ok) async {
    final hrs = TextEditingController(text: '${o.hours}');
    final note = TextEditingController();
    await hrSheet(context, ok ? 'Approve Overtime' : 'Reject Overtime', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrPersonHead(o.employeeName, o.employeeCode, sub: '${ymd(o.date)} • requested ${o.hours}h'),
      const SizedBox(height: 12),
      if (ok) ...[
        TextField(controller: hrs, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: Hr.deco('Approved hours *', Icons.timer_outlined)),
        const SizedBox(height: 10),
      ],
      TextField(controller: note, decoration: Hr.deco('Review remarks', Icons.notes_rounded)),
      const SizedBox(height: 14),
      HrButton(ok ? 'Approve' : 'Reject', ok ? Icons.check_rounded : Icons.close_rounded, () async {
        final h = double.tryParse(hrs.text.trim()) ?? 0;
        if (ok && (h <= 0 || h > o.hours)) return Hr.toast(c, 'Approved hours must be between 0 and ${o.hours}.', error: true);
        try {
          final m = await HrmsService.overtimeAction(o, ok, hours: h, note: note.text.trim());
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }

  /// POST overtime (OvertimeCreateRequest)
  Future<void> _add() async {
    if (_emps.isEmpty) return Hr.toast(context, 'No employees found.', error: true);
    var emp = _emps.first;
    var date = DateTime.now();
    final hrs = TextEditingController(text: '1'), reason = TextEditingController();
    await hrSheet(context, 'Apply Overtime', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      InkWell(
        onTap: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        child: InputDecorator(decoration: Hr.deco('Work date *', Icons.event_outlined), child: Text(ymd(date))),
      ),
      const SizedBox(height: 10),
      TextField(controller: hrs, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: Hr.deco('Requested hours *', Icons.timer_outlined)),
      const SizedBox(height: 10),
      TextField(controller: reason, decoration: Hr.deco('Reason *', Icons.notes_rounded)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(12)),
        child: const Text('Overtime counts only after 7:30 PM. The check-out on this date must be after 7:30 PM.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Hr.ink)),
      ),
      const SizedBox(height: 14),
      HrButton('Submit Overtime', Icons.send_rounded, () async {
        final h = double.tryParse(hrs.text.trim()) ?? 0;
        if (h <= 0) return Hr.toast(c, 'Please enter valid hours.', error: true);
        if (reason.text.trim().isEmpty) return Hr.toast(c, 'Please enter the reason.', error: true);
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
