import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import '../shared/presentation/notifications_screen.dart' show NotificationStore;
import 'package:go_router/go_router.dart';

import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_associate_services/associate_service.dart';
import '../../admin_customer_services/customer_service.dart';
import '../../admin_permissions_models/permissions_model.dart';
import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import '../../admin_plot_services/booking_service.dart';
import '../../core/storage/session_storage.dart';
import '../admin/common/widgets/admin_drawer.dart';
import 'employee_attendance_screen.dart';
import 'employee_leaves_screen.dart';
import '../admin/hrms/hrms_api.dart';

/// ═══════════════════════════════════════════════════════════════════
///  EMPLOYEE DASHBOARD
///  Employee = user created in Admin → Permission → Add Users.
///  Shows ONLY what Admin allowed in Set Permission (sidebar options):
///  profile/ID card · live stats · allowed module shortcuts · recent bookings
/// ═══════════════════════════════════════════════════════════════════
class EmployeeDashboardScreen extends StatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  State<EmployeeDashboardScreen> createState() => _EmployeeDashboardScreenState();
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? path;
  const _Stat(this.label, this.value, this.icon, this.color, [this.path]);
}

class _EmployeeDashboardScreenState extends State<EmployeeDashboardScreen> {
  static const _maroon = BkUi.maroon;
  static const _deep = BkUi.deep;
  static const _gold = BkUi.gold;

  bool _loading = true;
  UserDetailItem? _me;
  String _id = '';
  String _name = '';
  List<PremiumDrawerGroup> _groups = const [];
  int _allowedActions = 0;
  final List<_Stat> _stats = [];
  bool _statsLoading = false;
  List<BookingApiRecord> _recent = [];
  AttendanceDay? _todayAtt;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
    NotificationStore.load(); // bell badge count
  }

  bool _hasGroup(String g) => _groups.any((x) => x.title.toLowerCase() == g.toLowerCase());

  /// Path of an allowed sidebar option (null if not allowed) – matched by route
  String? _pathOf(String route) {
    for (final g in _groups) {
      for (final i in g.items) {
        if (i.path.split('?').first == route) return i.path;
      }
    }
    return null;
  }

  bool _has(String route) => _pathOf(route) != null;

  Future<void> _load() async {
    setState(() => _loading = true);
    _id = (await SessionStorage.getUserId()) ?? '';
    final allowed = await AdminSidebarAccess.load() ?? <String>{};
    _me = AdminSidebarAccess.me ?? await AdminSidebarAccess.savedUser();
    _name = (_me?.fullName ?? '').trim();
    if (_name.isEmpty) _name = ((await SessionStorage.getUserName()) ?? '').trim();
    if (_name.isEmpty) _name = _id;
    if (!mounted) return;
    setState(() {
      _groups = AdminSidebarAccess.filter(allowed);
      _allowedActions = allowed.where((k) => k.startsWith('menu_')).length;
      _loading = false;
    });
    _loadStats();
    _loadToday();
  }

  // ── My HR summary (month attendance · leave balances · holidays) ──
  final Map<DayMark, int> _monthCount = {};
  List<HrLeaveBalance> _balances = [];
  List<LeaveRequest> _myLeaves = [];
  List<HrHoliday> _holidays = [];
  bool _hrLoaded = false;

  Future<void> _loadToday() async {
    try {
      final n = DateTime.now();
      final m = await EmployeeAttendanceService.month(n.year, n.month);
      if (!EmployeeAttendanceService.lastWasLocal) await EmployeeAttendanceService.applyLeaves(m, n.year, n.month);
      final k = '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
      final count = <DayMark, int>{};
      for (var d = 1; d <= n.day; d++) {
        final day = DateTime(n.year, n.month, d);
        final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        final mk = EmployeeAttendanceService.mark(day, m[key]);
        count[mk] = (count[mk] ?? 0) + 1;
      }
      if (mounted) {
        setState(() {
          _todayAtt = m[k];
          _monthCount
            ..clear()
            ..addAll(count);
        });
      }
    } catch (_) {}
    _loadHr();
  }

  Future<void> _loadHr() async {
    try {
      final l = await EmployeeLeaveService.mine(markRead: false);
      _myLeaves = l;
      _balances = EmployeeLeaveService.balances;
    } catch (_) {}
    try {
      final n = DateTime.now();
      final h = HrmsApi.list(await HrmsApi.get(HrmsEndpoints.holidays, {'year': n.year, 'activeOnly': 'true'})).map(HrHoliday.fromJson).toList();
      final today = DateTime(n.year, n.month, n.day);
      _holidays = h.where((x) => x.active && !x.date.isBefore(today)).toList()..sort((a, b) => a.date.compareTo(b.date));
    } catch (_) {
      _holidays = [];
    }
    if (mounted) setState(() => _hrLoaded = true);
  }

  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  Widget _hrSummary() {
    final n = DateTime.now();
    int c(DayMark m) => _monthCount[m] ?? 0;
    Widget tile(String label, int v, Color col) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: col.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: col.withValues(alpha: 0.25))),
        child: Column(children: [
          Text('$v', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: col)),
          Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: col)),
        ]),
      ),
    );
    final pending = _myLeaves.where((l) => l.status.toLowerCase().contains('pend')).length;
    final last = _myLeaves.isEmpty ? null : _myLeaves.first;
    Color st(String s) {
      final l = s.toLowerCase();
      if (l.contains('approv')) return BkUi.green;
      if (l.contains('reject')) return BkUi.red;
      if (l.contains('cancel')) return BkUi.slate;
      return BkUi.goldDark;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _section('My HR Summary', Icons.badge_outlined, trailing: '${_mon[n.month - 1]} ${n.year}'),
      // month attendance
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.go('/employee/attendance'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BkUi.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('This Month Attendance', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: BkUi.ink)),
            const SizedBox(height: 10),
            Row(children: [
              tile('Present', c(DayMark.present), BkUi.green),
              const SizedBox(width: 6),
              tile('Late', c(DayMark.late), BkUi.goldDark),
              const SizedBox(width: 6),
              tile('Half-Day', c(DayMark.halfDay), BkUi.blue),
              const SizedBox(width: 6),
              tile('Absent', c(DayMark.absent), BkUi.red),
              const SizedBox(width: 6),
              tile('Leave', c(DayMark.leave), const Color(0xFF7A4A7E)),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      // leaves
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.go('/employee/leaves'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BkUi.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Expanded(child: Text('My Leaves', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: BkUi.ink))),
              if (pending > 0) BkUi.pill('$pending pending', BkUi.goldDark),
              const SizedBox(width: 6),
              const Text('Apply →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _maroon)),
            ]),
            const SizedBox(height: 8),
            if (_balances.isEmpty)
              Text(_hrLoaded ? 'No leave balance found yet.' : 'Loading…', style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700))
            else
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final b in _balances)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(10), border: Border.all(color: BkUi.line)),
                    child: Text('${b.leaveType.isEmpty ? b.leaveTypeCode : b.leaveType}: ${b.left % 1 == 0 ? b.left.toStringAsFixed(0) : b.left.toStringAsFixed(1)} left',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: BkUi.ink)),
                  ),
              ]),
            if (last != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Text('Last request: ${last.type} • ${last.from.day} ${_mon[last.from.month - 1]}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
                ),
                BkUi.pill(last.status, st(last.status)),
              ]),
            ],
          ]),
        ),
      ),
      if (_holidays.isNotEmpty) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BkUi.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Upcoming Holidays', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: BkUi.ink)),
            const SizedBox(height: 6),
            for (final h in _holidays.take(3))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Container(
                    width: 42,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(color: _maroon, borderRadius: BorderRadius.circular(8)),
                    child: Column(children: [
                      Text('${h.date.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                      Text(_mon[h.date.month - 1], style: const TextStyle(color: BkUi.goldLight, fontWeight: FontWeight.w800, fontSize: 9.5)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(h.name, style: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.ink))),
                ]),
              ),
          ]),
        ),
      ],
    ]);
  }

  Future<void> _loadStats() async {
    setState(() {
      _statsLoading = true;
      _stats.clear();
    });
    final jobs = <Future<void>>[];
    final stats = <_Stat>[];

    // Plot / Booking
    if (_hasGroup('Plot')) {
      jobs.add(BookingService.getBookings().then((b) {
        final active = b.where((x) => !x.status.toLowerCase().contains('cancel')).toList();
        final value = active.fold<double>(0, (a, x) => a + (x.totalAmount > 0 ? x.totalAmount : x.bookingAmount));
        final sorted = [...active]..sort((a, c) => c.bookingDate.compareTo(a.bookingDate));
        _recent = sorted.take(5).toList();
        stats.add(_Stat('Bookings', '${active.length}', Icons.bookmark_added_rounded, _maroon, _pathOf('/admin/plot/booking-list')));
        stats.add(_Stat('Booking Value', _short(value), Icons.currency_rupee_rounded, BkUi.goldDark, _pathOf('/admin/plot/booking-list')));
      }).catchError((_) {}));
      jobs.add(BookingService.fetchAllPlots().then((p) {
        final avail = p.where((x) => x.status.toLowerCase().contains('avail')).length;
        stats.add(_Stat('Plots Available', '$avail / ${p.length}', Icons.grid_view_rounded, BkUi.green, _pathOf('/admin/plot/status')));
      }).catchError((_) {}));
    }
    // Collection (Accounts or Payment Collection report)
    if (_hasGroup('Accounts') || _has('/admin/reports/collection')) {
      jobs.add(AccountsService.plotPayments().then((rows) {
        final now = DateTime.now();
        double today = 0, month = 0;
        for (final r in rows) {
          if (r.status.toLowerCase().contains('cancel')) continue;
          final d = DateTime.tryParse(r.s(['paymentDate', 'createdAt']))?.toLocal();
          if (d == null) continue;
          final amt = r.n(['amount']);
          if (d.year == now.year && d.month == now.month) {
            month += amt;
            if (d.day == now.day) today += amt;
          }
        }
        stats.add(_Stat("Today's Collection", _short(today), Icons.today_rounded, BkUi.blue,
            _pathOf('/admin/reports/collection') ?? _pathOf('/admin/accounts/approve-payment')));
        stats.add(_Stat('This Month', _short(month), Icons.calendar_month_rounded, BkUi.green,
            _pathOf('/admin/reports/collection') ?? _pathOf('/admin/accounts/approve-payment')));
      }).catchError((_) {}));
    }
    // Associates
    if (_hasGroup('Associate') || _hasGroup('Team')) {
      jobs.add(AssociateService.fetchLevelAssociates().then((a) {
        stats.add(_Stat('Associates', '${a.length}', Icons.groups_rounded, const Color(0xFF7A4A7E),
            _pathOf('/admin/associate/level-associate-list') ?? _pathOf('/admin/associate/direct-associate-list')));
      }).catchError((_) {}));
    }
    // Customers
    if (_hasGroup('Customer')) {
      jobs.add(CustomerService.fetchCustomers().then((c) {
        stats.add(_Stat('Customers', '${c.length}', Icons.people_alt_rounded, const Color(0xFF3F5E78), _pathOf('/admin/customers')));
      }).catchError((_) {}));
    }

    await Future.wait(jobs);
    if (!mounted) return;
    const order = ['Bookings', 'Booking Value', 'Plots Available', "Today's Collection", 'This Month', 'Associates', 'Customers'];
    stats.sort((a, b) => order.indexOf(a.label).compareTo(order.indexOf(b.label)));
    setState(() {
      _stats.addAll(stats);
      _statsLoading = false;
    });
  }

  static String _short(double v) {
    if (v >= 10000000) return '₹${(v / 10000000).toStringAsFixed(2)} Cr';
    if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(2)} L';
    return BkUi.rs(v);
  }

  Future<void> _refresh() async {
    await _load();
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    await _load();
    if (!mounted) return;
    setState(() => _syncing = false);
    BkUi.toast(context, 'Access synced • ${_groups.fold<int>(0, (a, g) => a + g.items.length)} modules');
  }

  int get _moduleCount => _groups.fold<int>(0, (a, g) => a + g.items.length);

  // ═══════════════════════ UI ═══════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Employee Dashboard', icon: Icons.badge_rounded, portalLabel: 'EMPLOYEE'),
      body: RefreshIndicator(
        color: _maroon,
        onRefresh: _refresh,
        child: _loading
            ? ListView(children: const [Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator(color: _maroon)))])
            : ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
          children: [
            _idCard(),
            _infoGrid(),
            _attendanceQuick(),
            _hrSummary(),
            if (_groups.isEmpty)
              _noAccess()
            else ...[
              _section('Authorized Work Modules', Icons.verified_user_rounded, trailing: '$_moduleCount authorized'),
              for (final g in _groups) _moduleGroup(g),
              if (_stats.isNotEmpty || _statsLoading) ...[_section('Live Overview', Icons.insights_rounded), _statsGrid()],
              if (_hasGroup('Plot')) ...[_section('Recent Bookings', Icons.receipt_long_rounded), _recentList()],
            ],
          ],
        ),
      ),
    );
  }

  // ── Welcome banner (like website office portal) ──
  Widget _idCard() {
    final photo = _me?.photo ?? '';
    Widget avatar;
    if (photo.startsWith('data:image')) {
      try {
        avatar = Image.memory(base64Decode(photo.split(',').last), fit: BoxFit.cover);
      } catch (_) {
        avatar = _initials();
      }
    } else if (photo.startsWith('http')) {
      avatar = Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _initials());
    } else {
      avatar = _initials();
    }
    final code = (_me?.empCode ?? '').isNotEmpty ? _me!.empCode : _id;
    final dept = (_me?.userType ?? '').trim();
    final h = DateTime.now().hour;
    final greet = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), _maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF3E3B5), _gold, Color(0xFF9C7A2E)])),
            child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), clipBehavior: Clip.antiAlias, child: avatar),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$greet,', style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12, fontWeight: FontWeight.w700)),
              Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.15)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _heroChip(Icons.badge_outlined, code.isEmpty ? 'EMPLOYEE' : code.toUpperCase()),
                _heroChip(Icons.apartment_rounded, dept.isEmpty ? 'Office Staff' : dept),
              ]),
            ]),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.10),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Sync access',
              onPressed: _syncing ? null : _sync,
              icon: _syncing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF3E3B5)))
                  : const Icon(Icons.sync_rounded, color: Color(0xFFF3E3B5)),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _bannerBtn('My Attendance', Icons.fingerprint_rounded, () => context.go('/employee/attendance')),
          const SizedBox(width: 8),
          _bannerBtn('My Leaves', Icons.event_available_rounded, () => context.go('/employee/leaves')),
        ]),
      ]),
    );
  }

  Widget _heroChip(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: _gold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20), border: Border.all(color: _gold.withValues(alpha: 0.4))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(i, size: 12, color: const Color(0xFFF3E3B5)),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(color: Color(0xFFF3E3B5), fontSize: 10.5, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _bannerBtn(String t, IconData i, VoidCallback? onTap, {bool outline = false}) => Expanded(
    child: Material(
      color: outline ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFF3E3B5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 42,
          decoration: outline ? BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: 0.35))) : null,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(i, size: 16, color: outline ? Colors.white : _deep),
            const SizedBox(width: 5),
            Flexible(
              child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: outline ? Colors.white : _deep)),
            ),
          ]),
        ),
      ),
    ),
  );

  // ── Profile strip (4 facts in one card) ──
  Widget _infoGrid() {
    final jd = DateTime.tryParse(_me?.joiningDate ?? '');
    final join = jd == null ? ((_me?.joiningDate ?? '').isEmpty ? '—' : _me!.joiningDate) : BkUi.uiDate(jd.toLocal());
    final desig = (_me?.userType ?? '').trim();
    Widget fact(IconData i, String k, String v) => Expanded(
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: BkUi.cream, shape: BoxShape.circle, border: Border.all(color: _gold.withValues(alpha: 0.35))),
          child: Icon(i, size: 16, color: _maroon),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: const TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: BkUi.slate)),
            const SizedBox(height: 2),
            Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: BkUi.ink)),
          ]),
        ),
      ]),
    );
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BkUi.card(),
      child: Column(children: [
        Row(children: [
          fact(Icons.work_outline_rounded, 'DESIGNATION', desig.isEmpty ? '—' : desig),
          fact(Icons.event_available_outlined, 'JOINED ON', join),
        ]),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: BkUi.line)),
        Row(children: [
          fact(Icons.verified_user_outlined, 'PERMISSIONS', '$_allowedActions granted'),
          fact(Icons.apps_rounded, 'MODULES', '$_moduleCount authorized'),
        ]),
      ]),
    );
  }

  // ── Today's attendance quick card ──
  Widget _attendanceQuick() {
    final a = _todayAtt;
    String hm(DateTime? t) {
      if (t == null) return '--:--';
      final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
      return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
    }

    final done = a?.checkOut != null;
    final inn = a?.checkIn != null;
    final color = !inn ? BkUi.red : (done ? BkUi.green : BkUi.goldDark);
    final label = !inn ? 'Not punched in' : (done ? 'Day completed' : 'Working now');
    String worked() {
      if (a?.checkIn == null) return '0h 00m';
      final d = a!.worked;
      return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
    }

    Widget time(String k, String v, IconData i) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(i, size: 13, color: _maroon),
            const SizedBox(width: 4),
            Text(k, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5, color: BkUi.slate)),
          ]),
          const SizedBox(height: 4),
          Text(v, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: BkUi.ink)),
        ]),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BkUi.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.fingerprint_rounded, color: _maroon, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text("Today's Attendance", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.ink))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          time('PUNCH IN', hm(a?.checkIn), Icons.login_rounded),
          const SizedBox(width: 8),
          time('PUNCH OUT', hm(a?.checkOut), Icons.logout_rounded),
          const SizedBox(width: 8),
          time('WORKED', worked(), Icons.timelapse_rounded),
        ]),
        const SizedBox(height: 12),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.go('/employee/attendance'),
            child: Ink(
              height: 46,
              decoration: BoxDecoration(
                gradient: done ? null : const LinearGradient(colors: [Color(0xFF8B1A2B), _maroon, _deep]),
                color: done ? BkUi.cream : null,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: done ? _gold.withValues(alpha: 0.5) : _maroon),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(!inn ? Icons.photo_camera_front_rounded : (done ? Icons.calendar_month_rounded : Icons.logout_rounded), size: 18, color: done ? _maroon : const Color(0xFFF3E3B5)),
                const SizedBox(width: 8),
                Text(!inn ? 'Punch In with Selfie' : (done ? 'View My Attendance' : 'Punch Out'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: done ? _maroon : Colors.white)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _initials() {
    final parts = _name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final t = parts.isEmpty ? 'E' : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Center(child: Text(t, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _maroon)));
  }

  Widget _section(String title, IconData icon, {String? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
    child: Row(children: [
      Icon(icon, size: 19, color: _maroon),
      const SizedBox(width: 6),
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
      const Spacer(),
      if (trailing != null) Text(trailing, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: BkUi.slate)),
    ]),
  );

  // ── Live stats ──
  Widget _statsGrid() {
    if (_statsLoading && _stats.isEmpty) {
      return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: _maroon)));
    }
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        for (final s in _stats)
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: s.path == null ? null : () => context.go(s.path!),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border(left: BorderSide(color: s.color, width: 4)),
                boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: s.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Icon(s.icon, size: 17, color: s.color),
                  ),
                  const Spacer(),
                  if (s.path != null) const Icon(Icons.arrow_outward_rounded, size: 15, color: BkUi.slate),
                ]),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(s.value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: s.color)),
                ),
                Text(s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: BkUi.slate)),
              ]),
            ),
          ),
      ],
    );
  }

  // ── Allowed modules ──
  Widget _moduleGroup(PremiumDrawerGroup g) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BkUi.card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [_maroon, _deep]), borderRadius: BorderRadius.circular(11)),
          child: Icon(g.icon, size: 17, color: _gold),
        ),
        const SizedBox(width: 9),
        Expanded(child: Text(g.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: BkUi.ink))),
        BkUi.pill('${g.items.length} Authorized', BkUi.green),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final i in g.items)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go(i.path),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration:
              BoxDecoration(color: const Color(0xFFFAF6F0), borderRadius: BorderRadius.circular(12), border: Border.all(color: BkUi.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(i.icon, size: 16, color: _maroon),
                const SizedBox(width: 6),
                Text(i.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: BkUi.ink)),
              ]),
            ),
          ),
      ]),
    ]),
  );

  // ── Recent bookings ──
  Widget _recentList() {
    if (_statsLoading && _recent.isEmpty) return const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(color: _maroon)));
    if (_recent.isEmpty) return BkUi.empty(Icons.inbox_outlined, 'No bookings yet');
    return Container(
      decoration: BkUi.card(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: [
          for (var i = 0; i < _recent.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: BkUi.line),
            ListTile(
              onTap: _pathOf('/admin/plot/booking-list') == null ? null : () => context.go(_pathOf('/admin/plot/booking-list')!),
              leading: CircleAvatar(
                backgroundColor: _maroon.withValues(alpha: 0.08),
                child: Text(
                  _recent[i].customerName.isEmpty ? 'C' : _recent[i].customerName[0].toUpperCase(),
                  style: const TextStyle(color: _maroon, fontWeight: FontWeight.w900),
                ),
              ),
              title: Text(_recent[i].customerName.isEmpty ? 'Customer' : _recent[i].customerName,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: BkUi.ink)),
              subtitle: Text(
                [_recent[i].siteName, if (_recent[i].plotNumber.isNotEmpty) 'Plot ${_recent[i].plotNumber}', _recent[i].bookingNumber]
                    .where((x) => x.isNotEmpty)
                    .join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(_short(_recent[i].totalAmount > 0 ? _recent[i].totalAmount : _recent[i].bookingAmount),
                    style: const TextStyle(fontWeight: FontWeight.w900, color: _maroon)),
                const SizedBox(height: 3),
                BkUi.pill(_recent[i].status.isEmpty ? 'Booked' : _recent[i].status, BkUi.statusColor(_recent[i].status)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _noAccess() => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(24),
    decoration: BkUi.card(),
    child: const Column(children: [
      Icon(Icons.lock_clock_rounded, size: 46, color: _maroon),
      SizedBox(height: 10),
      Text('No modules assigned yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
      SizedBox(height: 4),
      Text('Admin will give you access from Permission → Set Permission. Pull down to refresh.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: BkUi.slate, fontWeight: FontWeight.w600)),
    ]),
  );
}
