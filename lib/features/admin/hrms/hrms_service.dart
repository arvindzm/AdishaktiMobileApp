// HRMS admin service: backend first, demo data when the route is not ready.
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'hrms_api.dart';

class HrmsService {
  /// true when the last screen load used demo data (shows the orange banner)
  static bool lastDemo = false;

  static Future<HrResult<T>> _load<T>(String path, T Function(Map<String, dynamic>) f, List<T> Function() demo, [Map<String, dynamic>? q]) async {
    try {
      final d = await HrmsApi.get(path, q);
      return HrResult(HrmsApi.list(d).map(f).toList(), false);
    } on HrmsOffline {
      return HrResult(demo(), true);
    }
  }

  static Future<String> _write(Future<dynamic> Function() call, void Function() demoApply, String ok) async {
    try {
      final d = await call();
      return HrmsApi.message(d, ok);
    } on HrmsOffline {
      demoApply();
      return '$ok (demo mode, not saved on server)';
    }
  }

  // ───────────── profile (company + role chips) ─────────────
  static Future<(String company, String role)> profile() async {
    try {
      final j = HrmsApi.obj(await HrmsApi.get(HrmsEndpoints.profile));
      final c = hp(j, ['company.name', 'companyName', 'organization.name', 'tenant.name', 'user.company.name'], 'Adi Shakti');
      final code = hp(j, ['company.code', 'companyCode', 'tenant.code']);
      return (code.isEmpty ? c : '$c ($code)', hp(j, ['role', 'hrRole', 'user.role', 'roles.0'], 'ADMIN').toUpperCase());
    } catch (_) {
      return ('Adi Shakti', 'ADMIN');
    }
  }

  // ───────────── overview (dashboard numbers) ─────────────
  /// GET overview → raw map ({} when not available)
  static Future<Map<String, dynamic>> overview() async {
    try {
      return HrmsApi.obj(await HrmsApi.get(HrmsEndpoints.overview));
    } catch (_) {
      return {};
    }
  }

  // ───────────── employees ─────────────
  static Future<HrResult<HrEmployee>> employees() => _load(HrmsEndpoints.employees, HrEmployee.fromJson, () => _demoEmployees);

  static Future<String> saveEmployee(HrEmployee e, {required bool isNew}) => _write(
    () {
      final id = deptIds[e.department.toLowerCase()];
      if (deptIds.isNotEmpty) e.departmentId = id ?? '';
      return isNew ? HrmsApi.post(HrmsEndpoints.employees, e.toJson()) : HrmsApi.put('${HrmsEndpoints.employees}/${e.id}', e.toJson());
    },
    () {
      if (isNew) {
        e.id = 'demo-${DateTime.now().millisecondsSinceEpoch}';
        _demoEmployees.add(e);
      } else {
        final i = _demoEmployees.indexWhere((x) => x.id == e.id);
        if (i >= 0) _demoEmployees[i] = e;
      }
    },
    isNew ? 'Employee added' : 'Employee updated',
  );

  static Future<String> deleteEmployee(String id) =>
      _write(() => HrmsApi.delete('${HrmsEndpoints.employees}/$id'), () => _demoEmployees.removeWhere((x) => x.id == id), 'Employee deleted');

  static Future<String> uploadDocument(HrEmployee e, Uint8List bytes, String fileName) => _write(
    () async => HrmsApi.post(
      HrmsEndpoints.employeeDocs(e.id),
      FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName), 'title': fileName}),
    ),
    () => e.docs++,
    'Document uploaded',
  );

  // ───────────── departments / sites / shifts ─────────────
  /// department name (lower case) → id, filled by departments()
  static final Map<String, String> deptIds = {};

  /// GET departments; employees are grouped by departmentId (or name)
  static Future<List<HrDepartment>> departments(List<HrEmployee> staff) async {
    final out = <HrDepartment>[];
    try {
      out.addAll(HrmsApi.list(await HrmsApi.get(HrmsEndpoints.departments)).map(HrDepartment.fromJson).where((d) => d.name.isNotEmpty));
    } on HrmsOffline {
      // demo: group by names below
    }
    for (final d in out) {
      if (d.id.isNotEmpty) deptIds[d.name.toLowerCase()] = d.id;
    }
    for (final e in staff) {
      if (e.department.isEmpty && e.departmentId.isNotEmpty) {
        final m = out.where((d) => d.id == e.departmentId);
        if (m.isNotEmpty) e.department = m.first.name;
      }
      if (e.department.isNotEmpty && !out.any((d) => d.name == e.department)) out.add(HrDepartment(name: e.department));
    }
    for (final d in out) {
      d.staff = staff.where((e) => (d.id.isNotEmpty && e.departmentId == d.id) || e.department == d.name).toList();
    }
    return out;
  }

  /// POST departments · PUT departments/{id}
  static Future<String> saveDepartment(HrDepartment d) => _write(
    () => d.id.isEmpty ? HrmsApi.post(HrmsEndpoints.departments, d.toJson()) : HrmsApi.put('${HrmsEndpoints.departments}/${d.id}', d.toJson()),
    () {},
    d.id.isEmpty ? 'Department added' : 'Department updated',
  );

  /// DELETE departments/{id}
  static Future<String> deleteDepartment(HrDepartment d) => _write(() => HrmsApi.delete('${HrmsEndpoints.departments}/${d.id}'), () {}, 'Department deleted');

  /// site name → id (filled by sites())
  static final Map<String, String> siteIds = {};

  /// GET sites
  static Future<List<String>> sites(List<HrEmployee> staff) async {
    final out = <String>{};
    try {
      for (final j in HrmsApi.list(await HrmsApi.get(HrmsEndpoints.sites))) {
        final n = hp(j, ['name', 'title']);
        if (n.isEmpty) continue;
        out.add(n);
        final id = hp(j, ['id', '_id']);
        if (id.isNotEmpty) siteIds[n.toLowerCase()] = id;
      }
    } catch (_) {}
    out.addAll(staff.map((e) => e.site).where((s) => s.isNotEmpty));
    return out.toList();
  }

  static Future<HrResult<HrShift>> shifts() => _load(HrmsEndpoints.shifts, HrShift.fromJson, () => _demoShifts);

  /// POST shifts · PUT shifts/{id} (ShiftRequest)
  static Future<String> saveShift(HrShift sh, String code) => _write(
    () {
      final body = {'name': sh.name, 'code': code, 'startTime': sh.start, 'endTime': sh.end, 'graceMinutes': sh.graceMinutes, 'halfDayMinutes': 240, 'isActive': sh.active};
      return sh.id.isEmpty ? HrmsApi.post(HrmsEndpoints.shifts, body) : HrmsApi.put('${HrmsEndpoints.shifts}/${sh.id}', body);
    },
    () {},
    sh.id.isEmpty ? 'Shift added' : 'Shift updated',
  );

  /// POST shift-assignments {employeeId, shiftId, effectiveFrom, effectiveTo?}
  static Future<String> assignShift(HrEmployee emp, HrShift sh, DateTime from) => _write(
    () => HrmsApi.post(HrmsEndpoints.shiftAssignments, {'employeeId': emp.id, 'shiftId': sh.id, 'effectiveFrom': ymd(from)}),
    () => emp.shift = sh.name,
    'Shift assigned to ${emp.name}',
  );

  // ───────────── attendance ─────────────
  /// GET attendance/calendar?year&month (falls back to the attendance list for the month)
  static Future<HrResult<HrAttendance>> attendanceMonth(int year, int month) async {
    final last = DateTime(year, month + 1, 0);
    try {
      final d = await HrmsApi.get(HrmsEndpoints.attendanceCalendar, {'year': year, 'month': month});
      var cal = parseAttendance(d);
      if (cal.isEmpty) {
        final l = await HrmsApi.get(HrmsEndpoints.attendance, {'fromDate': ymd(DateTime(year, month, 1)), 'toDate': ymd(last), 'page': 1, 'limit': 1000});
        cal = parseAttendance(l);
      }
      await _mergeLeaves(cal, year, month);
      return HrResult(cal, false);
    } on HrmsOffline {
      return HrResult(_demoAttendance(year, month), true);
    }
  }

  /// Approved leaves (GET leaves) are shown as Leave on the attendance calendar.
  static Future<void> _mergeLeaves(List<HrAttendance> cal, int year, int month) async {
    try {
      final first = DateTime(year, month, 1), last = DateTime(year, month + 1, 0);
      final r = await HrmsApi.get(HrmsEndpoints.leaves, {'fromDate': ymd(first.subtract(const Duration(days: 31))), 'toDate': ymd(last), 'page': 1, 'limit': 500});
      for (final l in HrmsApi.list(r).map(HrLeave.fromJson)) {
        if (!l.status.toLowerCase().contains('approv')) continue;
        final info = '${l.leaveType} • Approved${l.reason.isEmpty ? '' : '\nReason: ${l.reason}'}${l.remarks.isEmpty ? '' : '\nRemarks: ${l.remarks}'}';
        for (var d = DateTime(l.from.year, l.from.month, l.from.day); !d.isAfter(DateTime(l.to.year, l.to.month, l.to.day)); d = d.add(const Duration(days: 1))) {
          if (d.isBefore(first) || d.isAfter(last)) continue;
          bool same(HrAttendance a) =>
              ymd(a.date) == ymd(d) &&
              ((l.employeeId.isNotEmpty && a.employeeId == l.employeeId) || (l.employeeCode.isNotEmpty && a.employeeCode == l.employeeCode));
          final hit = cal.where(same).toList();
          if (hit.isEmpty) {
            cal.add(HrAttendance(employeeId: l.employeeId, employeeCode: l.employeeCode, employeeName: l.employeeName, date: d, status: 'Leave')..note = info);
          } else {
            for (final a in hit) {
              a.note = info;
              if (a.checkIn == null) a.status = 'Leave';
            }
          }
        }
      }
    } catch (_) {}
  }

  /// GET attendance?workDate=YYYY-MM-DD
  static Future<HrResult<HrAttendance>> attendanceDay(DateTime d) async {
    try {
      final r = await HrmsApi.get(HrmsEndpoints.attendance, {'workDate': ymd(d), 'page': 1, 'limit': 1000});
      return HrResult(parseAttendance(r).where((a) => ymd(a.date) == ymd(d)).toList(), false);
    } on HrmsOffline {
      return HrResult(_demoAttendance(d.year, d.month).where((a) => ymd(a.date) == ymd(d)).toList(), true);
    }
  }

  /// "10:00" on a date → ISO date-time (local) for requestedCheckInAt / requestedCheckOutAt
  static String? isoAt(DateTime date, String hhmm) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(hhmm.trim());
    if (m == null) return null;
    return DateTime(date.year, date.month, date.day, int.parse(m.group(1)!), int.parse(m.group(2)!)).toUtc().toIso8601String();
  }

  /// POST attendance/check-in | check-out (AdminAttendancePunchRequest)
  static Future<String> adminPunch({required HrEmployee emp, required bool checkIn, required DateTime date, double? lat, double? lng, String remarks = ''}) => _write(
    () => HrmsApi.post(checkIn ? HrmsEndpoints.adminCheckIn : HrmsEndpoints.adminCheckOut, {
      'employeeId': emp.id,
      if (emp.siteId.isNotEmpty) 'siteId': emp.siteId,
      'workDate': ymd(date),
      if (lat != null) 'latitude': lat,
      if (lng != null) 'longitude': lng,
      if (remarks.isNotEmpty) 'remarks': remarks,
    }),
    () {},
    checkIn ? 'Check-in marked for ${emp.name}' : 'Check-out marked for ${emp.name}',
  );

  /// Accepts a flat list of day records, or per-employee groups
  /// ({employee, days:[…]} / {employee, days:{"2026-12-10": {…}}}).
  static List<HrAttendance> parseAttendance(dynamic d) {
    final out = <HrAttendance>[];
    for (final item in HrmsApi.list(d)) {
      dynamic kids;
      for (final k in ['days', 'attendance', 'records', 'calendar', 'entries', 'dates']) {
        if (item[k] is List || item[k] is Map) {
          kids = item[k];
          break;
        }
      }
      if (kids == null) {
        out.add(HrAttendance.fromJson(item));
        continue;
      }
      final emp = item['employee'] is Map ? item['employee'] : item;
      final rows = <Map<String, dynamic>>[];
      if (kids is List) {
        rows.addAll(kids.whereType<Map>().map((c) => Map<String, dynamic>.from(c)));
      } else if (kids is Map) {
        kids.forEach((k, v) {
          if (v is Map) rows.add({'date': '$k', ...Map<String, dynamic>.from(v)});
          if (v is String) rows.add({'date': '$k', 'status': v});
        });
      }
      for (final r in rows) {
        r.putIfAbsent('employee', () => emp);
        out.add(HrAttendance.fromJson(r));
      }
    }
    return out;
  }

  /// POST attendance/regularize (AttendanceRegularizationRequest)
  static Future<String> regularize({required HrEmployee emp, required DateTime date, required String inTime, required String outTime, required String reason, String requestedStatus = 'Present'}) => _write(
    () => HrmsApi.post(HrmsEndpoints.regularize, {
      'employeeId': emp.id,
      'workDate': ymd(date),
      if (isoAt(date, inTime) != null) 'requestedCheckInAt': isoAt(date, inTime),
      if (isoAt(date, outTime) != null) 'requestedCheckOutAt': isoAt(date, outTime),
      'requestedStatus': requestedStatus,
      'reason': reason,
    }),
    () {},
    'Regularization request saved',
  );

  /// PUT attendance/{id}/regularize/review {decision, reviewRemarks}
  static Future<String> regularizeAction(String id, bool approve, {String note = ''}) => _write(
    () => HrmsApi.put(HrmsEndpoints.regularizeReview(id), {'decision': approve ? 'Approved' : 'Rejected', 'reviewRemarks': note.isEmpty ? (approve ? 'Approved' : 'Rejected') : note}),
    () {},
    approve ? 'Regularization approved' : 'Regularization rejected',
  );

  // ───────────── leaves (real routes) ─────────────
  static Future<HrResult<HrLeave>> leaves({String? employeeId, String? status, DateTime? from, DateTime? to}) => _load(
    HrmsEndpoints.leaves,
    HrLeave.fromJson,
    () => _demoLeaves,
    {'employeeId': employeeId, 'status': status, 'fromDate': from == null ? null : ymd(from), 'toDate': to == null ? null : ymd(to), 'page': 1, 'limit': 200},
  );

  static Future<HrResult<HrLeaveBalance>> leaveBalances({String? employeeId, int? year}) =>
      _load(HrmsEndpoints.leaveBalances, HrLeaveBalance.fromJson, () => _demoBalances(), {'employeeId': employeeId, 'year': year ?? DateTime.now().year});

  static Future<HrResult<HrLeaveType>> leaveTypes() => _load(HrmsEndpoints.leaveTypes, HrLeaveType.fromJson, () => _demoLeaveTypes);

  /// approve / reject → PUT leaves/{id}/review · cancel → PUT leaves/{id}/cancel · cancel-request → PUT leaves/{id}/cancel-request
  static Future<String> leaveAction(HrLeave l, String action, {String note = ''}) => _write(
    () => switch (action) {
      'approve' => HrmsApi.put(HrmsEndpoints.leaveReview(l.id), {'decision': 'Approved', if (note.isNotEmpty) 'reviewRemarks': note, 'confirmWithFinalizedPayroll': false}),
      'reject' => HrmsApi.put(HrmsEndpoints.leaveReview(l.id), {'decision': 'Rejected', if (note.isNotEmpty) 'reviewRemarks': note, 'confirmWithFinalizedPayroll': false}),
      'cancel-request' => HrmsApi.put(HrmsEndpoints.leaveCancelRequest(l.id), {'reason': note.isEmpty ? 'Cancellation requested by admin' : note}),
      _ => HrmsApi.put(HrmsEndpoints.leaveCancel(l.id), {'reason': note.isEmpty ? 'Cancelled by admin' : note}),
    },
    () {
      l.status = switch (action) { 'approve' => 'Approved', 'reject' => 'Rejected', 'cancel-request' => 'Cancel Requested', _ => 'Cancelled' };
      l.reviewedBy = 'Admin';
      l.reviewedOn = DateTime.now();
      if (note.isNotEmpty) l.remarks = note;
    },
    switch (action) { 'approve' => 'Leave approved', 'reject' => 'Leave rejected', 'cancel-request' => 'Cancellation requested', _ => 'Leave cancelled' },
  );

  static Future<String> applyLeave({required HrEmployee emp, required HrLeaveType type, required DateTime from, required DateTime to, required String reason, bool halfDay = false}) => _write(
    () {
      if (type.id.isEmpty) throw Exception('Leave type ID not found. Please refresh the page.');
      return HrmsApi.post(HrmsEndpoints.leaves, {
        'employeeId': emp.id,
        'leaveTypeId': type.id,
        'fromDate': ymd(from),
        'toDate': ymd(to),
        'isHalfDay': halfDay,
        'reason': reason,
      });
    },
    () => _demoLeaves.insert(
      0,
      HrLeave(id: 'demo-${DateTime.now().millisecondsSinceEpoch}', employeeId: emp.id, employeeCode: emp.code, employeeName: emp.name, department: emp.department, leaveType: type.name, from: from, to: to, reason: reason, appliedOn: DateTime.now()),
    ),
    'Leave applied',
  );

  static Future<String> saveLeaveType(HrLeaveType t) {
    final body = {'code': t.code.isEmpty ? t.name.split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).join().toUpperCase() : t.code, 'name': t.name, 'isPaid': t.paid, 'defaultAnnualQuota': t.yearly};
    final isNew = t.id.isEmpty || t.id.startsWith('demo');
    return _write(
      () => isNew ? HrmsApi.post(HrmsEndpoints.leaveTypes, body) : HrmsApi.put('${HrmsEndpoints.leaveTypes}/${t.id}', body),
      () {
        final i = _demoLeaveTypes.indexWhere((x) => x.id == t.id && t.id.isNotEmpty);
        if (i >= 0) {
          _demoLeaveTypes[i] = t;
        } else {
          t.id = 'demo-${DateTime.now().millisecondsSinceEpoch}';
          _demoLeaveTypes.add(t);
        }
      },
      isNew ? 'Leave type added' : 'Leave type updated',
    );
  }

  /// POST leave-balances (upsert one employee's balance for a leave type)
  static Future<String> upsertLeaveBalance({required HrEmployee emp, required HrLeaveType type, required int year, required double allotted}) => _write(
    () => HrmsApi.post(HrmsEndpoints.leaveBalances, {'employeeId': emp.id, 'leaveTypeId': type.id, 'year': year, 'allotted': allotted}),
    () {},
    'Leave balance saved',
  );

  /// POST leave-balances/accrue (monthly leave accrual)
  static Future<String> accrueLeaves() => _write(() => HrmsApi.post(HrmsEndpoints.leaveAccrue, const <String, dynamic>{}), () {}, 'Monthly leave accrual done');

  // ───────────── holidays ─────────────
  static Future<HrResult<HrHoliday>> holidays(int year) async {
    // all holidays of the year (active + inactive); the screen shows the status
    return _load(HrmsEndpoints.holidays, HrHoliday.fromJson, () => _demoHolidays.where((h) => h.date.year == year).toList(), {'year': year});
  }

  /// POST holidays (HolidayRequest {name, date, siteId?, description?, isActive})
  static Future<String> addHoliday(String name, DateTime date, String site, String type) => _write(
    () => HrmsApi.post(HrmsEndpoints.holidays, {
      'name': name,
      'date': ymd(date),
      if (site != 'Common' && siteIds[site.toLowerCase()] != null) 'siteId': siteIds[site.toLowerCase()],
      'description': type,
      'isActive': true,
    }),
    () => _demoHolidays.add(HrHoliday(id: 'demo-${DateTime.now().millisecondsSinceEpoch}', name: name, date: date, site: site, type: type)),
    'Holiday added',
  );

  /// PUT holidays/{id} (HolidayRequest)
  static Future<String> updateHoliday(HrHoliday h, String name, DateTime date, String site, String description, bool active) => _write(
    () => HrmsApi.put('${HrmsEndpoints.holidays}/${h.id}', {
      'name': name,
      'date': ymd(date),
      'siteId': site == 'Common' ? null : siteIds[site.toLowerCase()],
      'description': description,
      'isActive': active,
    }),
    () {
      h.name = name;
      h.date = date;
      h.site = site;
      h.type = description;
      h.active = active;
    },
    'Holiday updated',
  );

  /// PUT holidays/{id}/deactivate (the API has no delete)
  static Future<String> deleteHoliday(HrHoliday h) =>
      _write(() => HrmsApi.send('PUT', HrmsEndpoints.holidayDeactivate(h.id)), () => h.active = false, 'Holiday deactivated');

  // ───────────── overtime ─────────────
  static Future<HrResult<HrOvertime>> overtime() => _load(HrmsEndpoints.overtime, HrOvertime.fromJson, () => _demoOvertime, {'page': 1, 'limit': 200});

  /// PUT overtime/{id}/review {decision, approvedHours, reviewRemarks}
  static Future<String> overtimeAction(HrOvertime o, bool approve, {double? hours, String note = ''}) => _write(
    () => HrmsApi.put(HrmsEndpoints.overtimeReview(o.id), {'decision': approve ? 'Approved' : 'Rejected', 'approvedHours': approve ? (hours ?? o.hours) : 0.0, 'reviewRemarks': note}),
    () => o.status = approve ? 'Approved' : 'Rejected',
    approve ? 'Overtime approved' : 'Overtime rejected',
  );

  static Future<String> addOvertime(HrEmployee emp, DateTime date, double hours, String reason) => _write(
    () => HrmsApi.post(HrmsEndpoints.overtime, {'employeeId': emp.id, 'workDate': ymd(date), 'requestedHours': hours, 'reason': reason}),
    () => _demoOvertime.insert(0, HrOvertime(id: 'demo-${DateTime.now().millisecondsSinceEpoch}', employeeName: emp.name, employeeCode: emp.code, date: date, hours: hours, amount: hours * 150, reason: reason)),
    'Overtime request added',
  );

  // ───────────── salary & payroll ─────────────
  static Future<HrResult<HrSalaryStructure>> salaryStructures() => _load(HrmsEndpoints.salaryStructures, HrSalaryStructure.fromJson, () => _demoStructures);

  /// POST salary-structures (SalaryRevisionRequest): a new revision from effectiveFrom
  static Future<String> saveSalaryStructure(HrSalaryStructure s) => _write(
    () => HrmsApi.post(HrmsEndpoints.salaryStructures, s.toJson()),
    () {
      final i = _demoStructures.indexWhere((x) => x.employeeCode == s.employeeCode);
      if (i >= 0) {
        _demoStructures[i] = s;
      } else {
        s.id = 'demo-${DateTime.now().millisecondsSinceEpoch}';
        _demoStructures.add(s);
      }
    },
    'Salary structure saved',
  );

  /// POST salary-structures (SalaryIncrementRequest {employeeId, isIncrement: true, incrementAmount, incrementReason})
  /// The server sets effectiveFrom to the 1st of next month.
  static Future<String> giveIncrement(HrSalaryStructure s, double amount, String reason) => _write(
    () => HrmsApi.post(HrmsEndpoints.salaryStructures, {'employeeId': s.employeeId, 'isIncrement': true, 'incrementAmount': amount, 'incrementReason': reason}),
    () {
      s.basic += amount;
      final n = DateTime.now();
      s.effectiveFrom = ymd(DateTime(n.year, n.month + 1, 1));
      s.remarks = reason;
    },
    'Increment of ${rs(amount)} saved',
  );

  /// Payroll run of the month (GET payrolls?year&month) — set by payroll()
  static HrPayrollRun? currentRun;

  /// Monthly payroll: payslips of the month (GET payslips?year&month), else the lines inside GET payrolls
  static Future<HrResult<HrPayslip>> payroll(int month, int year) async {
    try {
      final runs = HrmsApi.list(await HrmsApi.get(HrmsEndpoints.payrolls, {'month': month, 'year': year, 'page': 1, 'limit': 500}));
      // One payroll per employee (has netPayable) -> each row is that payroll; its id is used for submit / review / pay.
      final perEmployee = runs.isNotEmpty && runs.every((r) => r['payslips'] is! List && r['items'] is! List && r['lines'] is! List);
      if (perEmployee) {
        currentRun = null;
        final rows = [for (final r in runs) HrPayslip.fromJson(r)..payrollId = hp(r, ['id', '_id'])];
        for (final p in rows) {
          p.month = month;
          p.year = year;
        }
        return HrResult(rows, false);
      }
      currentRun = runs.isEmpty ? null : HrPayrollRun.fromJson(runs.first);
      var slips = HrmsApi.list(await HrmsApi.get(HrmsEndpoints.payslips, {'year': year, 'month': month})).map(HrPayslip.fromJson).toList();
      if (slips.isEmpty && runs.isNotEmpty) {
        final inner = runs.first['payslips'] ?? runs.first['items'] ?? runs.first['lines'] ?? runs.first['employees'];
        slips = HrmsApi.list(inner).map(HrPayslip.fromJson).toList();
      }
      for (final p in slips) {
        if (p.payrollId.isEmpty && currentRun != null) p.payrollId = currentRun!.id;
        p.month = month;
        p.year = year;
      }
      return HrResult(slips, false);
    } on HrmsOffline {
      currentRun = null;
      return HrResult(_demoPayroll.where((p) => p.month == month && p.year == year).toList(), true);
    }
  }

  /// GET payslips?year&month
  static Future<HrResult<HrPayslip>> payslips(int month, int year, {String? employeeId}) => _load(
    HrmsEndpoints.payslips,
    HrPayslip.fromJson,
    () => _demoPayroll.where((p) => p.month == month && p.year == year && ['approved', 'paid'].contains(p.status.toLowerCase())).toList(),
    {'month': month, 'year': year, 'employeeId': employeeId},
  );

  /// PUT payrolls/{id}/submit (no body)
  static Future<String> submitPayroll(String id, {HrPayslip? row}) =>
      _write(() => HrmsApi.send('PUT', HrmsEndpoints.payrollSubmit(id)), () => row?.status = 'Pending Approval', 'Payroll submitted for approval');

  /// PUT payrolls/{id}/review {decision, reviewRemarks}
  static Future<String> reviewPayroll(String id, bool approve, {String note = '', HrPayslip? row}) => _write(
    () => HrmsApi.put(HrmsEndpoints.payrollReview(id), {'decision': approve ? 'Approved' : 'Rejected', 'reviewRemarks': note}),
    () => row?.status = approve ? 'Approved' : 'Rejected',
    approve ? 'Payroll approved' : 'Payroll rejected',
  );

  /// POST payrolls/generate {month, year, employeeIds?, submitForApproval}
  static Future<String> generatePayroll(int month, int year, {bool submitForApproval = false}) => _write(
    () => HrmsApi.post(HrmsEndpoints.payrollGenerate, {'month': month, 'year': year, 'submitForApproval': submitForApproval}),
    () {
      _demoPayroll.removeWhere((p) => p.month == month && p.year == year && p.status != 'Paid');
      final att = _demoAttendance(year, month);
      final wd = DateTime(year, month + 1, 0).day.toDouble();
      for (final s in _demoStructures) {
        if (_demoPayroll.any((p) => p.month == month && p.year == year && p.employeeCode == s.employeeCode)) continue;
        final mine = att.where((a) => a.employeeCode == s.employeeCode);
        final absent = mine.where((a) => a.code == 'A').length + mine.where((a) => a.code == 'H').length * 0.5;
        final paid = wd - absent;
        final gross = s.gross * paid / wd;
        _demoPayroll.add(HrPayslip(
          id: 'demo-${s.employeeCode}-$month-$year',
          employeeName: s.employeeName,
          employeeCode: s.employeeCode,
          department: _demoEmployees.where((e) => e.code == s.employeeCode).map((e) => e.department).firstOrNull ?? '',
          month: month,
          year: year,
          workingDays: wd,
          paidDays: paid,
          gross: gross.roundToDouble(),
          deductions: s.deductions,
          net: (gross - s.deductions).roundToDouble(),
        ));
      }
    },
    'Payroll generated for ${hrMonths[month - 1]} $year',
  );

  static const paymentModes = ['Bank Transfer', 'NEFT/RTGS', 'IMPS', 'UPI', 'Cheque', 'Cash'];

  /// 1) POST files/upload (file + entityType "HrmsPayrollPayment", entityId payrollId, category "PaymentScreenshot") -> file id
  /// 2) POST payrolls/{id}/pay PayrollPaymentRequest {amountPaid (= netPayable), paymentDate, paymentMode, transactionRef, paymentScreenshotFileId, remarks}
  static Future<String> markPaid(
    HrPayslip p, {
    required DateTime date,
    required String mode,
    required String transactionRef,
    required Uint8List screenshot,
    required String fileName,
    String remarks = '',
  }) => _write(() async {
    final id = p.payrollId.isEmpty ? p.id : p.payrollId;
    final up = await HrmsApi.post(
      HrmsEndpoints.fileUpload,
      FormData.fromMap({
        'file': MultipartFile.fromBytes(screenshot, filename: fileName),
        'entityType': 'HrmsPayrollPayment',
        'entityId': id,
        'category': 'PaymentScreenshot',
      }),
    );
    final fileId = hp(HrmsApi.obj(up), ['id', '_id', 'fileId']);
    if (fileId.isEmpty) throw HrmsHttpError(0, 'Screenshot upload did not return a file id.');
    return HrmsApi.post(HrmsEndpoints.payrollPay(id), {
      'amountPaid': p.net,
      'paymentDate': ymd(date),
      'paymentMode': mode,
      'transactionRef': transactionRef,
      'paymentScreenshotFileId': fileId,
      'remarks': remarks,
    });
  }, () {
    p.status = 'Paid';
    p.paidOn = date;
  }, 'Payment recorded');

  /// GET payrolls with filters (one row per employee per month) — used by Payroll History
  static Future<HrResult<HrPayslip>> payrollRows({int? month, int? year, String? status, String? employeeId, String? department, String? site}) async {
    try {
      final d = await HrmsApi.get(HrmsEndpoints.payrolls, {
        'month': month,
        'year': year,
        'status': status,
        'employeeId': employeeId,
        'departmentName': department,
        'siteName': site,
        'page': 1,
        'limit': 500,
      });
      return HrResult([for (final r in HrmsApi.list(d)) HrPayslip.fromJson(r)..payrollId = hp(r, ['id', '_id'])], false);
    } on HrmsOffline {
      return HrResult(
        _demoPayroll.where((p) => (month == null || p.month == month) && (year == null || p.year == year) && (status == null || p.status.toLowerCase() == status.toLowerCase())).toList(),
        true,
      );
    }
  }

  /// POST payrolls/generate -> (message, problems such as "No salary structure found … for EMP-1")
  static Future<(String, List<String>)> generatePayrollWithErrors(int month, int year, {bool submitForApproval = false}) async {
    try {
      final d = await HrmsApi.post(HrmsEndpoints.payrollGenerate, {'month': month, 'year': year, 'submitForApproval': submitForApproval});
      final o = HrmsApi.obj(d);
      final errs = <String>[];
      for (final k in ['errors', 'skipped', 'failed', 'warnings']) {
        final v = o[k] ?? (d is Map ? d[k] : null);
        if (v is List) {
          for (final e in v) {
            errs.add(e is Map ? hp(Map<String, dynamic>.from(e), ['message', 'error', 'reason'], '$e') : '$e');
          }
        }
      }
      return (HrmsApi.message(d, 'Payroll generated for ${hrMonths[month - 1]} $year'), errs);
    } on HrmsOffline {
      final m = await generatePayroll(month, year, submitForApproval: submitForApproval);
      return (m, <String>[]);
    }
  }

  /// GET payroll/config
  static Future<Map<String, dynamic>> payrollConfig() async {
    try {
      return HrmsApi.obj(await HrmsApi.get(HrmsEndpoints.payrollConfig));
    } on HrmsOffline {
      return Map<String, dynamic>.from(_demoConfig);
    }
  }

  /// PUT payroll/config
  static Future<String> savePayrollConfig(Map<String, dynamic> body) =>
      _write(() => HrmsApi.put(HrmsEndpoints.payrollConfig, body), () => _demoConfig..clear()..addAll(body), 'Payroll rules saved');

  static final Map<String, dynamic> _demoConfig = {'workingDaysMode': 'Calendar', 'lateMarksPerHalfDay': 3, 'halfDayDeductionPercent': 50, 'overtimeRatePerHour': 150, 'overtimeStartTime': '19:30'};

  /// POST payrolls/reconcile-payments
  static Future<String> reconcilePayments() => _write(() => HrmsApi.post(HrmsEndpoints.payrollReconcile, const <String, dynamic>{}), () {}, 'Payments reconciled');

  /// GET payrolls (all runs)
  static Future<HrResult<HrPayrollRun>> payrollHistory() => _load(HrmsEndpoints.payrolls, HrPayrollRun.fromJson, () {
    final m = <String, HrPayrollRun>{};
    for (final p in _demoPayroll) {
      final r = m.putIfAbsent('${p.year}-${p.month}', () => HrPayrollRun(month: p.month, year: p.year, status: 'Paid', processedOn: DateTime(p.year, p.month + 1, 1)));
      r.employees++;
      r.gross += p.gross;
      r.net += p.net;
      if (p.status != 'Paid') r.status = 'Processed';
    }
    return m.values.toList()..sort((a, b) => (b.year * 12 + b.month).compareTo(a.year * 12 + a.month));
  });

  static Future<HrResult<HrActivity>> activities() => _load(HrmsEndpoints.auditLogs, HrActivity.fromJson, () => _demoActivities, {'page': 1, 'limit': 10});

  // ═════════════════════════ DEMO DATA ═════════════════════════
  static final List<HrEmployee> _demoEmployees = [
    HrEmployee(id: 'demo-1', code: 'EMP-100001', name: 'Demo Employee One', phone: '9000000001', email: 'one@example.com', department: 'HR Department', designation: 'HR Executive', site: 'Head Office', type: 'Full-Time', userId: 'emp-100001', shift: 'General Shift', joiningDate: '2025-04-01'),
    HrEmployee(id: 'demo-2', code: 'EMP-100002', name: 'Demo Employee Two', phone: '9000000002', email: 'two@example.com', department: 'Business Development Manager', designation: 'BDM', site: 'Head Office', type: 'Backoffice', userId: 'emp-100002', shift: 'General Shift', joiningDate: '2025-06-15'),
  ];

  static final List<HrShift> _demoShifts = [HrShift(id: 'demo-s1', name: 'General Shift', start: '10:00', end: '18:00')];

  static final List<HrHoliday> _demoHolidays = [
    HrHoliday(id: 'demo-h1', name: 'Republic Day', date: DateTime(2026, 1, 26)),
    HrHoliday(id: 'demo-h2', name: 'Holi', date: DateTime(2026, 3, 4)),
    HrHoliday(id: 'demo-h3', name: 'Independence Day', date: DateTime(2026, 8, 15)),
    HrHoliday(id: 'demo-h4', name: 'Diwali', date: DateTime(2026, 11, 8)),
    HrHoliday(id: 'demo-h5', name: 'Christmas', date: DateTime(2026, 12, 25)),
    HrHoliday(id: 'demo-h6', name: 'Republic Day', date: DateTime(2027, 1, 26)),
  ];

  static final List<HrLeaveType> _demoLeaveTypes = [
    HrLeaveType(id: 'demo-lt1', name: 'Paid Leave', code: 'PL', yearly: 12),
    HrLeaveType(id: 'demo-lt2', name: 'Sick Leave', code: 'SL', yearly: 6),
  ];

  static final List<HrLeave> _demoLeaves = [
    HrLeave(id: 'demo-l1', employeeId: 'demo-2', employeeCode: 'EMP-100002', employeeName: 'Demo Employee Two', department: 'Business Development Manager', leaveType: 'Paid Leave', from: _d(-1), to: _d(-1), reason: 'Personal work', status: 'Approved', reviewedBy: 'Admin', appliedOn: _d(-2), reviewedOn: _d(-2)),
    HrLeave(id: 'demo-l2', employeeId: 'demo-1', employeeCode: 'EMP-100001', employeeName: 'Demo Employee One', department: 'HR Department', leaveType: 'Sick Leave', from: _d(3), to: _d(4), reason: 'Doctor visit', appliedOn: _d(0)),
  ];

  static List<HrLeaveBalance> _demoBalances() => [
    for (final e in _demoEmployees)
      for (final t in _demoLeaveTypes)
        HrLeaveBalance(
          employeeName: e.name,
          employeeCode: e.code,
          leaveType: t.name,
          total: t.yearly,
          used: _demoLeaves.where((l) => l.employeeCode == e.code && l.leaveType == t.name && l.status == 'Approved').fold(0.0, (s, l) => s + l.days),
        ),
  ];

  static final List<HrOvertime> _demoOvertime = [
    HrOvertime(id: 'demo-o1', employeeName: 'Demo Employee One', employeeCode: 'EMP-100001', date: _d(-3), hours: 2, amount: 300, reason: 'Month-end reports', status: 'Approved'),
  ];

  static final List<HrSalaryStructure> _demoStructures = [
    HrSalaryStructure(id: 'demo-ss1', employeeName: 'Demo Employee One', employeeCode: 'EMP-100001', effectiveFrom: '2025-04-01', basic: 15000, hra: 6000, allowances: [HrSalaryLine('Conveyance', 1600), HrSalaryLine('Special Allowance', 2400)], deductionItems: [HrSalaryLine('PF', 1800), HrSalaryLine('Professional Tax', 200)])..employeeId = 'demo-1',
    HrSalaryStructure(id: 'demo-ss2', employeeName: 'Demo Employee Two', employeeCode: 'EMP-100002', effectiveFrom: '2025-06-15', basic: 18000, hra: 7200, allowances: [HrSalaryLine('Conveyance', 1600), HrSalaryLine('Special Allowance', 3200)], otherEarnings: [HrSalaryLine('Incentive', 1000)], deductionItems: [HrSalaryLine('PF', 2160), HrSalaryLine('TDS', 500)])..employeeId = 'demo-2',
  ];

  static final List<HrPayslip> _demoPayroll = [];

  static final List<HrActivity> _demoActivities = [
    HrActivity(action: 'ATTENDANCE_CHECK_OUT', by: 'emp-100001', at: _d(0)),
    HrActivity(action: 'VIEW_PRIVATE_FILE', by: 'admin', at: _d(0)),
    HrActivity(action: 'ATTENDANCE_CHECK_IN', by: 'emp-100001', at: _d(0)),
    HrActivity(action: 'ATTENDANCE_REGULARIZATION_APPROVED', by: 'admin', at: _d(-1)),
    HrActivity(action: 'LEAVE_APPROVED', by: 'admin', at: _d(-2)),
  ];

  static DateTime _d(int add) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + add);
  }

  /// Same result every time for the same month (so the calendar does not jump around).
  static List<HrAttendance> _demoAttendance(int year, int month) {
    final out = <HrAttendance>[];
    final today = _d(0);
    final last = DateTime(year, month + 1, 0).day;
    for (final e in _demoEmployees) {
      for (var day = 1; day <= last; day++) {
        final d = DateTime(year, month, day);
        if (d.isAfter(today)) break;
        String st;
        if (d.weekday == DateTime.sunday) {
          st = 'Week Off';
        } else if (_demoHolidays.any((h) => ymd(h.date) == ymd(d))) {
          st = 'Holiday';
        } else if (_demoLeaves.any((l) => l.employeeCode == e.code && l.status == 'Approved' && !d.isBefore(l.from) && !d.isAfter(l.to))) {
          st = 'On Leave';
        } else {
          final r = (e.code.hashCode ^ (year * 400 + month * 31 + day) * 2654435761).abs() % 100;
          st = r < 68 ? 'Present' : r < 78 ? 'Late' : r < 86 ? 'Half-Day' : 'Absent';
        }
        final works = st == 'Present' || st == 'Late' || st == 'Half-Day';
        final inAt = works ? DateTime(year, month, day, st == 'Late' ? 10 : 9, st == 'Late' ? 32 : 48) : null;
        final outAt = works && !(ymd(d) == ymd(today)) ? DateTime(year, month, day, st == 'Half-Day' ? 14 : 18, 5) : null;
        out.add(HrAttendance(
          id: 'demo-a-${e.code}-$day',
          employeeId: e.id,
          employeeCode: e.code,
          employeeName: e.name,
          department: e.department,
          date: d,
          status: st,
          checkIn: inAt,
          checkOut: outAt,
          inAddress: works ? 'Lucknow, Uttar Pradesh, India' : '',
          outAddress: outAt != null ? 'Lucknow, Uttar Pradesh, India' : '',
          inLat: works ? 26.8467 : null,
          inLng: works ? 80.9462 : null,
          outLat: outAt != null ? 26.8467 : null,
          outLng: outAt != null ? 80.9462 : null,
          lateMinutes: st == 'Late' ? 17 : 0,
        ));
      }
    }
    return out;
  }
}
