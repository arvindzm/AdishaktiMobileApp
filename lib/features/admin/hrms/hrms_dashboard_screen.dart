// HRMS Dashboard – same blocks as the web portal (/admin/hrms)
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'hrms_api.dart';
import 'hrms_attendance_parts.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

class HrmsDashboardScreen extends StatefulWidget {
  const HrmsDashboardScreen({super.key});
  @override
  State<HrmsDashboardScreen> createState() => _HrmsDashboardScreenState();
}

class _HrmsDashboardScreenState extends State<HrmsDashboardScreen> {
  bool _loading = true, _demo = false;
  int _month = DateTime.now().month, _year = DateTime.now().year;
  List<HrEmployee> _emps = [];
  List<HrAttendance> _month0 = [];
  List<HrLeave> _leaves = [];
  List<HrOvertime> _ot = [];
  List<HrShift> _shifts = [];
  List<HrHoliday> _holidays = [];
  List<HrActivity> _acts = [];
  List<HrDepartment> _depts = [];
  List<String> _sites = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<T> _safe<T>(Future<T> f, T fb) async {
    try {
      return await f;
    } catch (_) {
      return fb;
    }
  }

  Map<String, dynamic> _ov = {};

  /// number from GET overview (first matching key), else the value counted on the phone
  int _o(List<String> keys, int fallback) {
    for (final k in keys) {
      final v = num.tryParse(hp(_ov, [k]));
      if (v != null) return v.toInt();
    }
    return fallback;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    const none = HrResult<Never>([], false);
    final e = await _safe(HrmsService.employees(), none as HrResult<HrEmployee>);
    final res = await Future.wait([
      _safe<HrResult>(HrmsService.attendanceMonth(_year, _month), none),
      _safe<HrResult>(HrmsService.leaves(), none),
      _safe<HrResult>(HrmsService.overtime(), none),
      _safe<HrResult>(HrmsService.shifts(), none),
      _safe<HrResult>(HrmsService.holidays(_year), none),
      _safe<HrResult>(HrmsService.activities(), none),
    ]);
    final ov = await HrmsService.overview();
    final depts = await _safe(HrmsService.departments(e.items), <HrDepartment>[]);
    final sites = await _safe(HrmsService.sites(e.items), <String>[]);
    if (!mounted) return;
    setState(() {
      _emps = e.items;
      _month0 = res[0].items.cast<HrAttendance>();
      _leaves = res[1].items.cast<HrLeave>();
      _ot = res[2].items.cast<HrOvertime>();
      _shifts = res[3].items.cast<HrShift>();
      _holidays = res[4].items.cast<HrHoliday>();
      _acts = res[5].items.cast<HrActivity>();
      _depts = depts;
      _sites = sites;
      _ov = ov;
      _demo = e.demo || res[0].demo || res[1].demo;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _month0.where((a) => ymd(a.date) == ymd(now)).toList();
    int c(String code) => today.where((a) => a.code == code).length;
    final present = _o(['today.present', 'todayAttendance.present', 'attendance.present', 'presentToday', 'present'], c('P'));
    final late = _o(['today.late', 'todayAttendance.late', 'attendance.late', 'lateToday', 'late'], c('L'));
    final half = _o(['today.halfDay', 'todayAttendance.halfDay', 'attendance.halfDay', 'halfDay'], c('H'));
    final onLeave = _o(['today.onLeave', 'todayAttendance.onLeave', 'attendance.onLeave', 'onLeaveToday', 'onLeave'], c('LEAVE'));
    final marked = _o(['today.marked', 'todayAttendance.marked', 'attendance.marked', 'markedToday'], today.where((a) => a.checkIn != null).length);
    final totalEmp = _o(['employees.total', 'totalEmployees', 'employeeCount', 'employees'], _emps.length);
    final activeEmp = _o(['employees.active', 'activeEmployees'], _emps.where((e) => e.active).length);
    final unmarked = _o(['today.unmarked', 'todayAttendance.unmarked', 'attendance.unmarked', 'unmarked'], (activeEmp - present - late - half - onLeave).clamp(0, 9999));
    final pendLCount = _o(['pendingLeaves', 'leaves.pending', 'pendingApprovals.leaves'], -1);
    final pendL = _leaves.where((l) => l.status.toLowerCase() == 'pending').toList();
    final pendO = _ot.where((o) => o.status.toLowerCase() == 'pending').toList();
    final upcoming = _holidays.where((h) => !h.date.isBefore(DateTime(now.year, now.month, now.day))).toList()..sort((a, b) => a.date.compareTo(b.date));

    return HrmsScaffold(
      page: 'HRMS Dashboard',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Total Employees', '$totalEmp', '$activeEmp Active', Icons.people_alt_outlined),
          HrStat("Today's Attendance", '$marked', '$late Late • $onLeave On Leave • $unmarked Unmarked', Icons.schedule_rounded, tone: Hr.green),
          HrStat('Pending Approvals', '${(pendLCount >= 0 ? pendLCount : pendL.length) + pendO.length}', '${pendLCount >= 0 ? pendLCount : pendL.length} Leave • ${pendO.length} Overtime', Icons.hourglass_empty_rounded, tone: Hr.amber),
          HrStat('Org Structure', '${_depts.length} / ${_sites.length}', '${_shifts.where((s) => s.active).length} Active Shifts', Icons.corporate_fare_rounded, tone: Hr.purple),
        ]),
        const SizedBox(height: 12),
        HrSection(
          title: "Today's Attendance Snapshot",
          subtitle: ymd(now),
          icon: Icons.insights_rounded,
          action: 'Open Attendance →',
          onAction: () => context.go('/admin/hrms/attendance'),
          child: LayoutBuilder(builder: (ctx, box) {
            final items = [('Present', present, Hr.green, Icons.check_circle_rounded), ('Late', late, Hr.amber, Icons.timer_outlined), ('Half-Day', half, Hr.blue, Icons.timelapse_rounded), ('On Leave', onLeave, Hr.purple, Icons.beach_access_rounded), ('Absent', unmarked, Hr.red, Icons.person_off_outlined)];
            final per = box.maxWidth > 640 ? 5 : 3;
            final w = (box.maxWidth - (per - 1) * 8) / per;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final i in items)
                Container(
                  width: w,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [i.$3.withValues(alpha: 0.10), i.$3.withValues(alpha: 0.03)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: i.$3.withValues(alpha: 0.22)),
                  ),
                  child: Column(children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: i.$3, shape: BoxShape.circle, boxShadow: [BoxShadow(color: i.$3.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 2))]),
                      child: Icon(i.$4, size: 16, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text('${i.$2}', style: TextStyle(fontSize: 20, height: 1, color: i.$3, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(i.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w800)),
                  ]),
                ),
            ]);
          }),
        ),
        HrSection(
          title: 'Monthly Attendance Calendar (All Employees)',
          icon: Icons.calendar_month_outlined,
          subtitle: "Tap any employee's day badge to view punch-in/out times, location, and selfies.",
          action: 'Full Attendance →',
          onAction: () => context.go('/admin/hrms/attendance?tab=2'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              HrDrop(value: hrMonths[_month - 1], items: hrMonths, width: 140, onChanged: (v) {
                _month = hrMonths.indexOf(v) + 1;
                _load();
              }),
              const SizedBox(width: 8),
              HrDrop(value: '$_year', items: [for (var y = now.year - 2; y <= now.year + 1; y++) '$y'], width: 90, onChanged: (v) {
                _year = int.parse(v);
                _load();
              }),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Expanded(child: HrLegend()),
              IconButton(tooltip: 'API details', onPressed: () => showHrApiDetails(context, HrmsEndpoints.attendance), icon: const Icon(Icons.info_outline_rounded, size: 19, color: Hr.slate)),
            ]),
            const SizedBox(height: 10),
            HrMonthGrid(year: _year, month: _month, employees: _emps, records: _month0, holidays: _holidays),
          ]),
        ),
        _two(
          HrSection(
            title: 'Department Summary',
            icon: Icons.apartment_outlined,
            action: 'Manage',
            onAction: () => context.go('/admin/hrms/departments'),
            child: _depts.isEmpty
                ? const HrEmpty('No active departments.')
                : Column(children: [for (final d in _depts) _row(d.name, '${d.staff.length} staff', '${d.staff.where((e) => e.active).length} active', icon: Icons.apartment_outlined)]),
          ),
          HrSection(
            title: 'Site-Wise Employee Summary',
            icon: Icons.location_on_outlined,
            action: 'Manage',
            onAction: () => context.go('/admin/hrms/employees'),
            child: _sites.isEmpty
                ? const HrEmpty('No active sites.')
                : Column(children: [for (final s in _sites) _row(s, '${_emps.where((e) => e.site == s).length} staff', '', icon: Icons.location_on_outlined)]),
          ),
        ),
        _two(
          HrSection(
            title: 'Pending Leave Approvals',
            icon: Icons.edit_calendar_outlined,
            action: 'Review All',
            onAction: () => context.go('/admin/hrms/leaves'),
            child: pendL.isEmpty
                ? const HrEmpty('No pending leave applications.')
                : Column(children: [for (final l in pendL.take(5)) _row(l.employeeName, '${l.leaveType} • ${l.days} day(s)', '${Hr.nice(l.from)} → ${Hr.nice(l.to)}', person: true)]),
          ),
          HrSection(
            title: 'Pending Overtime Approvals',
            icon: Icons.more_time_outlined,
            action: 'Review All',
            onAction: () => context.go('/admin/hrms/overtime'),
            child: pendO.isEmpty
                ? const HrEmpty('No pending overtime requests.')
                : Column(children: [for (final o in pendO.take(5)) _row(o.employeeName, '${o.hours}h on ${Hr.nice(o.date)}', o.reason, person: true)]),
          ),
        ),
        LayoutBuilder(builder: (ctx, box) {
          final kids = [
            HrSection(
              title: 'Active Shifts',
              icon: Icons.av_timer_rounded,
              action: 'View',
              onAction: () => _shiftsSheet(),
              child: _shifts.where((s) => s.active).isEmpty
                  ? const HrEmpty('No active shifts.')
                  : Column(children: [for (final s in _shifts.where((s) => s.active)) _row(s.name, '${s.start} – ${s.end}', 'Grace ${s.graceMinutes}m', icon: Icons.schedule_rounded)]),
            ),
            HrSection(
              title: 'Upcoming Holidays',
              icon: Icons.event_outlined,
              action: 'Calendar',
              onAction: () => context.go('/admin/hrms/holidays'),
              child: upcoming.isEmpty
                  ? const HrEmpty('No upcoming holidays.')
                  : Column(children: [for (final h in upcoming.take(5)) _row(h.name, Hr.nice(h.date), h.site, icon: Icons.celebration_outlined)]),
            ),
            HrSection(
              title: 'Recent Activities',
              icon: Icons.verified_user_outlined,
              action: 'Logs',
              onAction: () => _logsSheet(),
              child: _acts.isEmpty
                  ? const HrEmpty('No recent activity.')
                  : Column(children: [
                for (final a in _acts.take(6))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      Expanded(child: Text(a.action, style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Hr.blue, fontWeight: FontWeight.w700))),
                      Text(a.by, style: const TextStyle(fontSize: 10.5, color: Hr.slate)),
                    ]),
                  ),
              ]),
            ),
          ];
          if (box.maxWidth < 760) return Column(children: kids);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < kids.length; i++) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: kids[i])],
          ]);
        }),
      ],
    );
  }

  Widget _two(Widget a, Widget b) => LayoutBuilder(
    builder: (ctx, box) => box.maxWidth < 760
        ? Column(children: [a, b])
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]),
  );

  Widget _row(String a, String b, String c, {IconData? icon, bool person = false}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Hr.line))),
    child: Row(children: [
      if (person)
        Hr.avatar(a, size: 32)
      else
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.gold.withValues(alpha: 0.4))),
          child: Icon(icon ?? Icons.circle_outlined, size: 16, color: Hr.maroon),
        ),
      const SizedBox(width: 10),
      Expanded(child: Text(a, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Hr.ink))),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(b, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Hr.ink)),
        if (c.isNotEmpty) Text(c, style: const TextStyle(fontSize: 10.5, color: Hr.slate)),
      ]),
    ]),
  );

  void _shiftsSheet() => hrSheet(context, 'Shifts', (c, set) => Column(children: [
    if (_shifts.isEmpty) const HrEmpty('No shifts configured.'),
    for (final s in _shifts) _row(s.name, '${s.start} – ${s.end}', s.active ? 'Active • Grace ${s.graceMinutes}m' : 'Inactive', icon: Icons.schedule_rounded),
  ]));

  void _logsSheet() => hrSheet(context, 'Audit Logs', (c, set) => Column(children: [
    if (_acts.isEmpty) const HrEmpty('No logs.'),
    for (final a in _acts) _row(a.action, a.by, a.at == null ? '' : '${Hr.date(a.at)} ${hm12(a.at)}', icon: Icons.history_rounded),
  ]));
}
