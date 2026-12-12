// ═══════════════════════════════════════════════════════════════════
//  HR Management (HRMS) – Admin API + models + demo fallback
//  Every list tries the backend first (/v1/hrms/...). If the server
//  cannot be reached or the route does not exist yet, demo data is used
//  so the screens still work (orange "Demo data" banner).
// ═══════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../admin_plot_services/booking_service.dart';
import '../../../core/storage/session_storage.dart';

/// All HRMS routes in one place, relative to the base URL (…/api/v1).
class HrmsEndpoints {
  static const employees = '/employees'; // GET ?search&department&site&status · POST · PUT/DELETE /:id
  static String employeeDocs(String id) => '/employees/$id/documents'; // POST multipart file
  static const departments = '/departments'; // GET
  static const overview = '/overview'; // GET dashboard stats
  static const eligibleUsers = '/employees/eligible-users'; // GET
  static const attendance = '/attendance'; // GET ?employeeId&siteId&status&workDate&fromDate&toDate&regularizationStatus&page&limit
  static const attendanceCalendar = '/attendance/calendar'; // GET ?year&month&employeeId&siteId&departmentId
  static const attendanceMonthlySummary = '/attendance/monthly-summary'; // GET ?year&month&employeeId&siteId
  static const adminCheckIn = '/attendance/check-in'; // POST {employeeId,siteId?,workDate,latitude?,longitude?,remarks?}
  static const adminCheckOut = '/attendance/check-out'; // POST same body
  static const regularize = '/attendance/regularize'; // POST {employeeId,workDate,requestedCheckInAt?,requestedCheckOutAt?,requestedStatus,reason}
  static String regularizeReview(String id) => '/attendance/$id/regularize/review'; // PUT {decision,reviewRemarks}
  // ── Leaves (exact routes from backend HrmsApiService.kt) ──
  static const leaves = '/leaves'; // GET ?employeeId&status&fromDate&toDate&page&limit · POST (apply for employee)
  static String leaveReview(String id) => '/leaves/$id/review'; // PUT {decision, reviewRemarks?, confirmWithFinalizedPayroll}
  static String leaveCancelRequest(String id) => '/leaves/$id/cancel-request'; // PUT {reason}
  static String leaveCancel(String id) => '/leaves/$id/cancel'; // PUT {reason} (admin)
  static const leaveBalances = '/leave-balances'; // GET ?employeeId&year · POST upsert
  static const leaveAccrue = '/leave-balances/accrue'; // POST (monthly accrual)
  static const leaveTypes = '/leave-types'; // GET · POST · PUT /:id
  // ── Employee self service ──
  static const myLeaves = '/my-leaves'; // GET leaves + balances · POST apply
  static const myLeaveDocument = '/my-leaves/document'; // POST multipart file -> data.id
  static String myLeaveCancel(String id) => '/my-leaves/$id/cancel'; // PUT {reason}
  static const myLeaveNotificationsRead = '/my-leaves/notifications/read-all'; // PATCH
  static const myRegularize = '/my-attendance/regularize'; // POST
  // ── Holidays (HolidayRequest {name, date, siteId?, description?, isActive}) ──
  static const holidays = '/holidays'; // GET ?year&siteId&activeOnly · POST · PUT /:id
  static String holidayDeactivate(String id) => '/holidays/$id/deactivate'; // PUT
  // ── Overtime ──
  static const overtime = '/overtime'; // GET ?employeeId&status&fromDate&toDate&page&limit · POST {employeeId, workDate, requestedHours, reason}
  static const overtimeSummary = '/overtime/summary'; // GET ?employeeId&fromDate&toDate
  static String overtimeReview(String id) => '/overtime/$id/review'; // PUT {decision, approvedHours, reviewRemarks}
  // ── Sites & shifts ──
  static const sites = '/sites'; // GET ?activeOnly · POST · PUT/DELETE /:id (SiteRequest)
  static const shifts = '/shifts'; // GET · POST · PUT /:id (ShiftRequest)
  static String shiftDeactivate(String id) => '/shifts/$id/deactivate'; // PUT
  static const shiftAssignments = '/shift-assignments'; // GET ?employeeId · POST {employeeId, shiftId, effectiveFrom, effectiveTo?}
  static String shiftAssignmentDeactivate(String id) => '/shift-assignments/$id/deactivate'; // PUT
  // ── Payroll ──
  static const payrollConfig = '/payroll/config'; // GET · PUT
  static const salaryStructures = '/salary-structures'; // GET ?employeeId&activeOnly · POST revision or increment
  static const payrolls = '/payrolls'; // GET ?year&month&status
  static const payrollGenerate = '/payrolls/generate'; // POST {month, year, employeeIds?, submitForApproval}
  static String payrollSubmit(String id) => '/payrolls/$id/submit'; // PUT
  static String payrollReview(String id) => '/payrolls/$id/review'; // PUT {decision, reviewRemarks}
  static String payrollPay(String id) => '/payrolls/$id/pay'; // POST PayrollPaymentRequest
  static const payrollReconcile = '/payrolls/reconcile-payments'; // POST
  static const payslips = '/payslips'; // GET ?employeeId&year&month · GET /:id
  // ── Reports, audit, files, auth ──
  static String report(String category) => '/reports/$category'; // GET ?year&month
  static const auditLogs = '/audit-logs'; // GET ?page&limit
  static const fileUpload = '/files/upload'; // POST multipart "file" + entityType, entityId, category
  static String file(String id) => '/files/$id'; // GET bytes
  static const profile = '/auth/me'; // GET current HRMS user (company + role)
}

class HrmsApi {
  static String get _root => 'http://${BookingService.serverIp}:5000';

  /// Backend base is ".../api/v1/" (HrmsApiFactory.BASE_URL). Some servers mount
  /// HRMS under ".../api/v1/hrms/", so both are tried; the one that works is remembered.
  static List<String> get prefixes => ['$_root/api/v1/hrms', '$_root/api/v1', '$_root/v1/hrms'];
  static List<String> get _bases => prefixes;
  static String? _base; // remembered once one works

  /// Only for tests: skip the network and use demo data.
  static bool forceDemo = false;

  static final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6), receiveTimeout: const Duration(seconds: 30)));

  static Future<Options> _opts() async {
    final t = (await SessionStorage.getToken()) ?? '';
    return Options(headers: {'Accept': 'application/json', if (t.isNotEmpty) 'Authorization': 'Bearer $t'});
  }

  static List<String> get _order => [if (_base != null) _base!, ..._bases.where((b) => b != _base)];

  /// Sends a request, trying each base until one has the route.
  /// Throws [HrmsOffline] when no base has the route (or server is down).
  static Future<dynamic> send(String method, String path, {Map<String, dynamic>? query, Object? body}) async {
    if (forceDemo) throw HrmsOffline();
    DioException? last;
    for (final b in _order) {
      try {
        final r = await _dio.request('$b$path',
            data: body, queryParameters: query?..removeWhere((k, v) => v == null || '$v'.isEmpty), options: (await _opts()).copyWith(method: method));
        _base = b;
        _remember(path, r.realUri.toString(), r.data);
        return r.data;
      } on DioException catch (e) {
        last = e;
        final c = e.response?.statusCode;
        if (c == null || c == 404 || c == 405) continue;
        throw HrmsHttpError(c, _msg(e));
      }
    }
    debugPrint('[HRMS] $method $path -> ${last?.response?.statusCode ?? 'no response'}');
    throw HrmsOffline();
  }

  /// Last server answer per path (for the "API details" button on screens).
  static final Map<String, (String url, String body)> lastResponse = {};
  static void _remember(String path, String url, dynamic data) {
    String body;
    try {
      body = const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      body = '$data';
    }
    lastResponse[path] = (url, body.length > 6000 ? '${body.substring(0, 6000)}\n…' : body);
  }

  /// Selfie by file id. Tries the likely view routes; accepts image bytes or JSON {url}.
  static final Map<String, Uint8List?> _photoCache = {};
  // ── Place name from GPS (reverse geocoding, works on Android and web) ──
  static final Map<String, String> _places = {};
  static final Dio _geo = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6), receiveTimeout: const Duration(seconds: 8)));

  /// true when an address is only "26.85569, 80.94433" (no place name)
  static bool isCoords(String a) => RegExp(r'^\s*-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?\s*$').hasMatch(a);

  /// "Hazratganj, Lucknow, Uttar Pradesh, India" for a GPS point ('' if not found)
  static Future<String> placeName(double lat, double lng) async {
    final k = '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
    if (_places.containsKey(k)) return _places[k]!;
    String out = '';
    try {
      final r = await _geo.get('https://api.bigdatacloud.net/data/reverse-geocode-client',
          queryParameters: {'latitude': lat, 'longitude': lng, 'localityLanguage': 'en'});
      final j = r.data is Map ? Map<String, dynamic>.from(r.data) : <String, dynamic>{};
      final parts = <String>[];
      for (final x in [hp(j, ['locality']), hp(j, ['city']), hp(j, ['principalSubdivision']), hp(j, ['countryName'])]) {
        if (x.isNotEmpty && !parts.contains(x)) parts.add(x);
      }
      out = parts.join(', ');
    } catch (_) {}
    if (out.isEmpty) {
      try {
        final r = await _geo.get('https://nominatim.openstreetmap.org/reverse',
            queryParameters: {'format': 'jsonv2', 'lat': lat, 'lon': lng, 'zoom': 14, 'accept-language': 'en'});
        final j = r.data is Map ? Map<String, dynamic>.from(r.data) : <String, dynamic>{};
        final parts = <String>[];
        for (final x in [hp(j, ['address.suburb', 'address.neighbourhood']), hp(j, ['address.city', 'address.town', 'address.village']), hp(j, ['address.state']), hp(j, ['address.country'])]) {
          if (x.isNotEmpty && !parts.contains(x)) parts.add(x);
        }
        out = parts.join(', ');
      } catch (_) {}
    }
    if (out.isNotEmpty) _places[k] = out;
    return out;
  }

  static Future<Uint8List?> photoBytes(String id) async {
    if (_photoCache.containsKey(id)) return _photoCache[id];
    final opts = (await _opts()).copyWith(responseType: ResponseType.bytes);
    for (final b in _order) {
      for (final p in ['/my-attendance/photo/$id', '/files/$id']) {
        try {
          final r = await _dio.get<List<int>>('$b$p', options: opts);
          final bytes = Uint8List.fromList(r.data ?? const []);
          final type = r.headers.value('content-type') ?? '';
          if (type.contains('json')) {
            final j = jsonDecode(utf8.decode(bytes));
            final url = hp(j is Map ? j : {}, ['data.url', 'data.signedUrl', 'url', 'signedUrl', 'data.fileUrl']);
            if (url.isEmpty) continue;
            final img = await _dio.get<List<int>>(url.startsWith('http') ? url : '$_root$url', options: opts);
            return _photoCache[id] = Uint8List.fromList(img.data ?? const []);
          }
          if (bytes.isNotEmpty) return _photoCache[id] = bytes;
        } catch (_) {}
      }
    }
    return _photoCache[id] = null;
  }

  static Future<dynamic> get(String path, [Map<String, dynamic>? q]) => send('GET', path, query: q);
  static Future<dynamic> post(String path, Object body) => send('POST', path, body: body);
  static Future<dynamic> put(String path, Object body) => send('PUT', path, body: body);
  static Future<dynamic> patch(String path, [Object? body]) => send('PATCH', path, body: body ?? const {});
  static Future<dynamic> delete(String path) => send('DELETE', path);

  /// Readable server error, including validation details ({errors:[{field,msg}]}).
  static String _msg(DioException e) {
    final d = e.response?.data;
    final code = e.response?.statusCode;
    if (d is! Map) return 'Request failed ($code)';
    var m = '${d['message'] ?? (d['error'] is String ? d['error'] : '') ?? ''}'.trim();
    final details = <String>[];
    void add(dynamic x) {
      if (x is Map) {
        final f = '${x['path'] ?? x['field'] ?? x['param'] ?? x['property'] ?? ''}'.replaceAll(RegExp(r'[\[\]"]'), '');
        final t = '${x['msg'] ?? x['message'] ?? x['error'] ?? ''}';
        if (t.isNotEmpty) details.add(f.isEmpty || t.contains(f) ? t : '$f: $t');
      } else if (x is String && x.isNotEmpty) {
        details.add(x);
      }
    }

    for (final k in ['errors', 'details', 'issues']) {
      final v = d[k] ?? (d['error'] is Map ? (d['error'] as Map)[k] : null);
      if (v is List) v.forEach(add);
      if (v is Map) v.forEach((f, t) => add({'field': f, 'msg': t is List ? t.join(', ') : t}));
    }
    if (d['error'] is Map && m.isEmpty) m = '${(d['error'] as Map)['message'] ?? ''}';
    if (details.isNotEmpty) m = [if (m.isNotEmpty) m, ...details.take(4)].join('\n• ');
    return m.isNotEmpty ? m : 'Request failed ($code)';
  }

  static String message(dynamic d, String fallback) {
    final m = d is Map ? (d['message'] ?? '').toString() : '';
    return m.isNotEmpty ? m : fallback;
  }

  static List<Map<String, dynamic>> list(dynamic d) {
    if (d is List) return d.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (d is Map) {
      for (final k in ['data', 'items', 'rows', 'records', 'results', 'list', 'docs', 'attendance', 'attendances', 'calendar', 'employees', 'days', 'leaves', 'applications']) {
        final v = d[k];
        if (v is List) return list(v);
        if (v is Map) {
          final x = list(v);
          if (x.isNotEmpty) return x;
        }
      }
    }
    return [];
  }

  static Map<String, dynamic> obj(dynamic d) {
    if (d is Map && d['data'] is Map) return Map<String, dynamic>.from(d['data'] as Map);
    if (d is Map) return Map<String, dynamic>.from(d);
    return {};
  }
}

/// Server answered with an error (400, 401, 422, 500 …).
class HrmsHttpError implements Exception {
  final int status;
  final String message;
  HrmsHttpError(this.status, this.message);
  @override
  String toString() => message;
}

class HrmsOffline implements Exception {
  @override
  String toString() => 'Server not reachable';
}

// ───────────────────────── helpers ─────────────────────────
String hp(Map j, List<String> keys, [String fb = '']) {
  for (final k in keys) {
    Object? v = j;
    for (final part in k.split('.')) {
      v = v is Map ? v[part] : (v is List && int.tryParse(part) != null && int.parse(part) < v.length ? v[int.parse(part)] : null);
    }
    if (v != null && v is! Map && v is! List && '$v'.trim().isNotEmpty && '$v' != 'null') return '$v'.trim();
  }
  return fb;
}

double hn(Map j, List<String> keys) => double.tryParse(hp(j, keys).replaceAll(',', '')) ?? 0;

DateTime? hd(Map j, List<String> keys) {
  final s = hp(j, keys);
  return s.isEmpty ? null : DateTime.tryParse(s)?.toLocal();
}

String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String hm12(DateTime? t) {
  if (t == null) return '—';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'am' : 'pm'}';
}

const hrMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String rs(double v) {
  final s = v.abs().round().toString();
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${v < 0 ? '-' : ''}₹${parts.join(',')},$last3';
}

// ───────────────────────── models ─────────────────────────
class HrEmployee {
  String id, code, name, phone, email, department, designation, site, type, userId, status, shift, joiningDate;
  String departmentId = '', siteId = '', linkedUserId = '';
  int docs;
  HrEmployee({
    required this.id,
    required this.code,
    required this.name,
    this.phone = '',
    this.email = '',
    this.department = '',
    this.designation = '',
    this.site = '',
    this.type = 'Full-Time',
    this.userId = '',
    this.status = 'Active',
    this.shift = '',
    this.joiningDate = '',
    this.docs = 0,
  });
  factory HrEmployee.fromJson(Map<String, dynamic> j) => HrEmployee(
    id: hp(j, ['id', '_id', 'employeeId']),
    code: hp(j, ['employeeCode', 'code', 'empCode', 'userCode', 'username']),
    name: hp(j, ['name', 'fullName', 'employeeName', 'user.name'], '${hp(j, ['firstName'])} ${hp(j, ['lastName'])}'.trim()),
    phone: hp(j, ['phone', 'mobile', 'mobileNo', 'user.phone']),
    email: hp(j, ['email', 'user.email']),
    department: hp(j, ['department.name', 'departmentName', 'department', 'userType']),
    designation: hp(j, ['designation.name', 'designation', 'jobTitle']),
    site: hp(j, ['site.name', 'siteName', 'site']),
    type: hp(j, ['employmentType', 'type', 'category'], 'Full-Time'),
    userId: hp(j, ['user.username', 'userId', 'loginId', 'username']),
    status: hp(j, ['status', 'employmentStatus'], 'Active'),
    shift: hp(j, ['shift.name', 'shiftName', 'shift']),
    joiningDate: hp(j, ['joiningDate', 'dateOfJoining', 'doj']),
    docs: int.tryParse(hp(j, ['documentsCount', 'privateDocsCount'], '0')) ?? 0,
  )
    ..departmentId = j['departmentId'] is Map ? hp(j, ['departmentId.id', 'departmentId._id']) : hp(j, ['departmentId', 'department.id', 'department._id'])
    ..siteId = j['siteId'] is Map ? hp(j, ['siteId.id', 'siteId._id']) : hp(j, ['siteId', 'site.id', 'site._id'])
    ..linkedUserId = j['userId'] is Map ? hp(j, ['userId.id', 'userId._id']) : hp(j, ['user.id', 'user._id', 'userId']);

  /// Local copy (keeps ids that toJson does not carry)
  HrEmployee copy() => HrEmployee(id: id, code: code, name: name, phone: phone, email: email, department: department, designation: designation, site: site, type: type, userId: userId, status: status, shift: shift, joiningDate: joiningDate, docs: docs)
    ..departmentId = departmentId
    ..siteId = siteId
    ..linkedUserId = linkedUserId;

  /// EmployeeRequest {employeeCode, firstName, lastName?, email?, phone?, departmentId?, siteId?, designation?, employmentType?, joiningDate?, status?, reportingManagerId?, userId?}
  Map<String, dynamic> toJson() {
    final parts = name.trim().split(RegExp(r'\s+'));
    return {
      'employeeCode': code,
      'firstName': parts.first,
      if (parts.length > 1) 'lastName': parts.sublist(1).join(' '),
      if (email.isNotEmpty) 'email': email,
      if (phone.isNotEmpty) 'phone': phone,
      if (departmentId.isNotEmpty) 'departmentId': departmentId,
      if (siteId.isNotEmpty) 'siteId': siteId,
      if (designation.isNotEmpty) 'designation': designation,
      if (type.isNotEmpty) 'employmentType': type, // "Full-Time" (as in EmployeeRequest)
      if (joiningDate.isNotEmpty) 'joiningDate': joiningDate.length >= 10 ? joiningDate.substring(0, 10) : joiningDate,
      if (status.isNotEmpty) 'status': status, // "Active"
      if (linkedUserId.isNotEmpty) 'userId': linkedUserId,
    };
  }
  bool get active => status.toLowerCase() == 'active';
}

class HrAttendance {
  String id, employeeId, employeeCode, employeeName, department, status, regularization, inAddress, outAddress, inPhoto, outPhoto, inPhotoId, outPhotoId;
  DateTime date;
  DateTime? checkIn, checkOut;
  double? inLat, inLng, outLat, outLng;
  int lateMinutes;
  String note = ''; // approved leave details for this day
  HrAttendance({
    this.id = '',
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    required this.date,
    this.department = '',
    this.status = '',
    this.regularization = 'None',
    this.checkIn,
    this.checkOut,
    this.inAddress = '',
    this.outAddress = '',
    this.inPhoto = '',
    this.outPhoto = '',
    this.inPhotoId = '',
    this.outPhotoId = '',
    this.inLat,
    this.inLng,
    this.outLat,
    this.outLng,
    this.lateMinutes = 0,
  });
  factory HrAttendance.fromJson(Map<String, dynamic> j) {
    DateTime? t(List<String> k) {
      final s = hp(j, k);
      if (s.isEmpty) return null;
      final p = DateTime.tryParse(s);
      if (p != null) return p.toLocal();
      final m = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([AaPp][Mm])?$').firstMatch(s);
      if (m == null) return null;
      var h = int.parse(m.group(1)!);
      final ap = (m.group(3) ?? '').toUpperCase();
      if (ap == 'PM' && h < 12) h += 12;
      if (ap == 'AM' && h == 12) h = 0;
      final d0 = hd(j, ['date', 'attendanceDate', 'workDate', 'day']) ?? DateTime.now();
      return DateTime(d0.year, d0.month, d0.day, h, int.parse(m.group(2)!));
    }

    double? n(List<String> k) => double.tryParse(hp(j, k));
    const inK = ['checkIn', 'punchIn', 'in', 'checkInDetails', 'firstCheckIn'];
    const outK = ['checkOut', 'punchOut', 'out', 'checkOutDetails', 'lastCheckOut'];
    List<String> sub(List<String> parents, List<String> keys) => [for (final p in parents) for (final k in keys) '$p.$k'];
    final checkIn = t([...sub(inK, ['time', 'at', 'timestamp', 'punchedAt', 'createdAt']), 'checkInTime', 'checkInAt', 'checkedInAt', 'punchInTime', 'punchInAt', 'inTime', 'firstIn', 'checkIn', 'punchIn']);
    final d = hd(j, ['date', 'attendanceDate', 'workDate', 'attendanceDay', 'day', 'punchDate']) ?? checkIn ?? hd(j, ['createdAt']) ?? DateTime.now();
    String photo(List<String> parents, List<String> flat) => hp(j, [...sub(parents, ['photoUrl', 'photo.url', 'photo.signedUrl', 'selfieUrl', 'imageUrl', 'photo']), ...flat]);
    String photoId(List<String> parents, List<String> flat) => hp(j, [...sub(parents, ['photoFileId', 'photoId', 'photo._id', 'photo.id', 'selfieFileId', 'fileId']), ...flat]);
    return HrAttendance(
      id: hp(j, ['_id', 'id', 'attendanceId']),
      employeeId: hp(j, ['employee._id', 'employee.id', 'employeeId._id', 'employeeId.id', 'employeeId', 'employee', 'userId']),
      employeeCode: hp(j, ['employee.employeeCode', 'employeeId.employeeCode', 'employee.code', 'employeeCode', 'empCode', 'employee.user.username', 'user.username']),
      employeeName: hp(j, ['employee.name', 'employee.fullName', 'employeeId.name', 'employeeId.fullName', 'employeeName', 'name', 'user.name']),
      department: hp(j, ['employee.department.name', 'employee.department', 'employeeId.department.name', 'department.name', 'department']),
      date: DateTime(d.year, d.month, d.day),
      status: hp(j, ['status', 'attendanceStatus', 'dayStatus', 'finalStatus', 'code']),
      regularization: hp(j, ['regularization.status', 'regularizationStatus', 'regularization'], 'None'),
      checkIn: checkIn,
      checkOut: t([...sub(outK, ['time', 'at', 'timestamp', 'punchedAt', 'createdAt']), 'checkOutTime', 'checkOutAt', 'checkedOutAt', 'punchOutTime', 'punchOutAt', 'outTime', 'lastOut', 'checkOut', 'punchOut']),
      inAddress: hp(j, [...sub(inK, ['address', 'location.address', 'locationName', 'place']), 'checkInAddress', 'checkInLocation', 'inAddress']),
      outAddress: hp(j, [...sub(outK, ['address', 'location.address', 'locationName', 'place']), 'checkOutAddress', 'checkOutLocation', 'outAddress']),
      inPhoto: photo(inK, ['checkInPhotoUrl', 'checkInSelfieUrl', 'checkInPhoto', 'inPhoto']),
      outPhoto: photo(outK, ['checkOutPhotoUrl', 'checkOutSelfieUrl', 'checkOutPhoto', 'outPhoto']),
      inPhotoId: photoId(inK, ['checkInPhotoFileId', 'checkInPhotoId', 'checkInPhoto._id', 'inPhotoFileId']),
      outPhotoId: photoId(outK, ['checkOutPhotoFileId', 'checkOutPhotoId', 'checkOutPhoto._id', 'outPhotoFileId']),
      inLat: n([...sub(inK, ['latitude', 'lat', 'location.latitude', 'location.lat', 'location.coordinates.1']), 'checkInLatitude', 'checkInLat']),
      inLng: n([...sub(inK, ['longitude', 'lng', 'location.longitude', 'location.lng', 'location.coordinates.0']), 'checkInLongitude', 'checkInLng']),
      outLat: n([...sub(outK, ['latitude', 'lat', 'location.latitude', 'location.lat', 'location.coordinates.1']), 'checkOutLatitude', 'checkOutLat']),
      outLng: n([...sub(outK, ['longitude', 'lng', 'location.longitude', 'location.lng', 'location.coordinates.0']), 'checkOutLongitude', 'checkOutLng']),
      lateMinutes: int.tryParse(hp(j, ['lateMinutes', 'lateBy', 'lateByMinutes'], '0').split('.').first) ?? 0,
    );
  }
  double get hours {
    if (checkIn == null || checkOut == null) return 0;
    final m = checkOut!.difference(checkIn!).inMinutes;
    return m <= 0 ? 0 : m / 60;
  }

  /// P, L, H, A, LEAVE, WO, HL
  String get code {
    final s = status.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    const exact = {'p': 'P', 'l': 'L', 'h': 'H', 'hd': 'H', 'a': 'A', 'wo': 'WO', 'hl': 'HL', 'lv': 'LEAVE', 'ol': 'LEAVE'};
    if (exact.containsKey(s)) return exact[s]!;
    if (s.contains('leave')) return 'LEAVE';
    if (s.contains('half')) return 'H';
    if (s.contains('late')) return 'L';
    if (s.contains('weekoff') || s == 'wo') return 'WO';
    if (s.contains('holiday')) return 'HL';
    if (s.contains('present')) return 'P';
    if (s.contains('absent')) return 'A';
    return checkIn != null ? 'P' : 'A';
  }
}

class HrLeave {
  String id, employeeId, employeeCode, employeeName, department, leaveType, reason, remarks, status, reviewedBy;
  DateTime from, to;
  DateTime? appliedOn, reviewedOn;
  double balance;
  HrLeave({
    this.id = '',
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    required this.leaveType,
    required this.from,
    required this.to,
    this.department = '',
    this.reason = '',
    this.remarks = '',
    this.status = 'Pending',
    this.reviewedBy = '',
    this.appliedOn,
    this.reviewedOn,
    this.balance = 0,
  });
  factory HrLeave.fromJson(Map<String, dynamic> j) => HrLeave(
    id: hp(j, ['id', '_id']),
    employeeId: hp(j, ['employee.id', 'employee._id', 'employeeId.id', 'employeeId._id', 'employeeId']),
    employeeCode: hp(j, ['employee.employeeCode', 'employeeId.employeeCode', 'employeeCode', 'empCode']),
    employeeName: hp(j, ['employee.fullName', 'employeeId.fullName'], hEmpName(j)),
    department: hp(j, ['employee.department.name', 'employee.department', 'employeeId.department.name', 'employeeId.department', 'department']),
    leaveType: hp(j, ['leaveType.name', 'leaveTypeId.name', 'leaveTypeName', 'leaveType', 'type'], 'Leave'),
    from: hd(j, ['fromDate', 'startDate', 'from']) ?? DateTime.now(),
    to: hd(j, ['toDate', 'endDate', 'to']) ?? hd(j, ['fromDate', 'startDate', 'from']) ?? DateTime.now(),
    reason: hp(j, ['reason']),
    remarks: hp(j, ['remarks', 'reviewRemarks', 'comment']),
    status: hp(j, ['status'], 'Pending'),
    reviewedBy: hp(j, ['reviewedBy.name', 'reviewedByName', 'reviewedBy', 'approvedBy.name', 'approvedBy']),
    appliedOn: hd(j, ['appliedOn', 'createdAt']),
    reviewedOn: hd(j, ['reviewedOn', 'reviewedAt', 'approvedAt', 'updatedAt']),
    balance: hn(j, ['balance', 'remainingBalance', 'availableBalance']),
  );
  int get days => to.difference(from).inDays.abs() + 1;
}

class HrLeaveType {
  String id, name, code;
  double yearly;
  bool paid;
  HrLeaveType({this.id = '', required this.name, this.code = '', this.yearly = 0, this.paid = true});
  factory HrLeaveType.fromJson(Map<String, dynamic> j) => HrLeaveType(
    id: hp(j, ['id', '_id', 'leaveTypeId', 'uuid']),
    name: hp(j, ['name', 'title', 'leaveTypeName']),
    code: hp(j, ['code', 'shortCode']),
    yearly: hn(j, ['defaultAnnualQuota', 'yearlyQuota', 'annualQuota', 'annualAllowance', 'quota', 'daysPerYear', 'totalDays', 'maxDaysPerYear']),
    paid: hp(j, ['isPaid', 'paid'], 'true') != 'false',
  );
}

class HrLeaveBalance {
  String employeeName, employeeCode, leaveType, leaveTypeId, leaveTypeCode;
  double total, used;
  double? available; // when the server sends the balance directly
  HrLeaveBalance({required this.employeeName, required this.employeeCode, required this.leaveType, this.leaveTypeId = '', this.leaveTypeCode = '', this.total = 0, this.used = 0, this.available});
  factory HrLeaveBalance.fromJson(Map<String, dynamic> j) => HrLeaveBalance(
    leaveTypeId: j['leaveTypeId'] is Map ? hp(j, ['leaveTypeId.id', 'leaveTypeId._id']) : hp(j, ['leaveTypeId', 'leaveType.id', 'leaveType._id', 'typeId']),
    leaveTypeCode: hp(j, ['leaveType.code', 'leaveTypeId.code', 'leaveTypeCode', 'code']),
    employeeName: hp(j, ['employee.name', 'employeeId.name', 'employeeName']),
    employeeCode: hp(j, ['employee.employeeCode', 'employeeId.employeeCode', 'employeeCode']),
    leaveType: hp(j, ['leaveType.name', 'leaveTypeId.name', 'leaveTypeName', 'leaveType']),
    total: hn(j, ['total', 'allotted', 'allocated', 'entitled', 'opening', 'openingBalance', 'accrued']),
    used: hn(j, ['used', 'taken', 'consumed', 'availed']),
    available: double.tryParse(hp(j, ['balance', 'available', 'remaining', 'closingBalance'])),
  );
  double get left => available ?? total - used;
}

/// Employee name from a nested employee object (name / fullName / firstName + lastName)
String hEmpName(Map<String, dynamic> j) {
  final n = hp(j, ['employee.name', 'employee.fullName', 'employeeId.name', 'employeeName', 'name']);
  if (n.isNotEmpty) return n;
  return '${hp(j, ['employee.firstName', 'employeeId.firstName', 'firstName'])} ${hp(j, ['employee.lastName', 'employeeId.lastName', 'lastName'])}'.trim();
}

String hEmpCode(Map<String, dynamic> j) => hp(j, ['employee.employeeCode', 'employeeId.employeeCode', 'employeeCode']);

class HrHoliday {
  String id, name, site, type;
  String siteId = '';
  DateTime date;
  bool active = true;
  HrHoliday({this.id = '', required this.name, required this.date, this.site = 'Common', this.type = 'Public'});
  factory HrHoliday.fromJson(Map<String, dynamic> j) => HrHoliday(
    id: hp(j, ['id', '_id']),
    name: hp(j, ['name', 'title']),
    date: hd(j, ['date', 'holidayDate']) ?? DateTime.now(),
    site: hp(j, ['site.name', 'siteName', 'siteId.name'], 'Common'),
    type: hp(j, ['description', 'type', 'holidayType']),
  )
    ..active = hp(j, ['isActive'], 'true') != 'false'
    ..siteId = j['siteId'] is Map ? hp(j, ['siteId.id', 'siteId._id']) : hp(j, ['siteId', 'site.id', 'site._id']);
}

class HrOvertime {
  String id, employeeName, employeeCode, reason, status;
  String employeeId = '', reviewRemarks = '';
  DateTime date;
  double hours, amount;
  double approvedHours = 0, calculatedHours = 0;
  HrOvertime({this.id = '', required this.employeeName, required this.employeeCode, required this.date, this.hours = 0, this.amount = 0, this.reason = '', this.status = 'Pending'});
  factory HrOvertime.fromJson(Map<String, dynamic> j) => HrOvertime(
    id: hp(j, ['id', '_id']),
    employeeName: hEmpName(j),
    employeeCode: hEmpCode(j),
    date: hd(j, ['workDate', 'date', 'overtimeDate']) ?? DateTime.now(),
    hours: hn(j, ['requestedHours', 'hours', 'overtimeHours']),
    amount: hn(j, ['amount', 'overtimeAmount', 'payableAmount', 'approvedAmount']),
    reason: hp(j, ['reason', 'remarks']),
    status: hp(j, ['status'], 'Pending'),
  )
    ..employeeId = j['employeeId'] is Map ? hp(j, ['employeeId.id', 'employeeId._id']) : hp(j, ['employeeId', 'employee.id', 'employee._id'])
    ..approvedHours = hn(j, ['approvedHours'])
    ..calculatedHours = hn(j, ['calculatedHours', 'eligibleHours'])
    ..reviewRemarks = hp(j, ['reviewRemarks']);
}

class HrShift {
  String id, name, start, end;
  int graceMinutes;
  bool active;
  HrShift({this.id = '', required this.name, required this.start, required this.end, this.graceMinutes = 15, this.active = true});
  factory HrShift.fromJson(Map<String, dynamic> j) => HrShift(
    id: hp(j, ['id', '_id']),
    name: hp(j, ['name']),
    start: hp(j, ['startTime', 'start']),
    end: hp(j, ['endTime', 'end']),
    graceMinutes: int.tryParse(hp(j, ['graceMinutes', 'grace'], '15')) ?? 15,
    active: hp(j, ['isActive', 'active', 'status'], 'true').toLowerCase() != 'false' && hp(j, ['status'], 'active').toLowerCase() != 'inactive',
  );
}

/// SalaryLineItem {name, amount}
class HrSalaryLine {
  String name;
  double amount;
  HrSalaryLine(this.name, this.amount);
  Map<String, dynamic> toJson() => {'name': name, 'amount': amount};
  static List<HrSalaryLine> listFrom(dynamic v) => v is List
      ? [
          for (final x in v)
            if (x is Map) HrSalaryLine(hp(Map<String, dynamic>.from(x), ['name', 'title', 'label']), hn(Map<String, dynamic>.from(x), ['amount', 'value'])),
        ]
      : <HrSalaryLine>[];
}

/// Salary structure (GET salary-structures). Saved as SalaryRevisionRequest
/// {employeeId, effectiveFrom, basicSalary, hra, allowances[], otherEarnings[], deductions[], remarks}.
class HrSalaryStructure {
  String id, employeeName, employeeCode, effectiveFrom, remarks;
  String employeeId = '', createdBy = '';
  bool isIncrement = false;
  double incrementAmount = 0, incrementPercent = 0, previousGross = 0;
  double basic, hra;
  int revision;
  bool active;
  List<HrSalaryLine> allowances, otherEarnings, deductionItems;
  HrSalaryStructure({
    this.id = '',
    required this.employeeName,
    required this.employeeCode,
    this.effectiveFrom = '',
    this.basic = 0,
    this.hra = 0,
    this.remarks = '',
    this.revision = 0,
    this.active = true,
    List<HrSalaryLine>? allowances,
    List<HrSalaryLine>? otherEarnings,
    List<HrSalaryLine>? deductionItems,
  })  : allowances = allowances ?? [],
        otherEarnings = otherEarnings ?? [],
        deductionItems = deductionItems ?? [];
  factory HrSalaryStructure.fromJson(Map<String, dynamic> j) {
    final ded = j['deductions'];
    return HrSalaryStructure(
      id: hp(j, ['id', '_id']),
      employeeName: hEmpName(j),
      employeeCode: hEmpCode(j),
      effectiveFrom: hp(j, ['effectiveFrom', 'startDate']),
      basic: hn(j, ['basicSalary', 'basic', 'earnings.basic']),
      hra: hn(j, ['hra', 'earnings.hra']),
      remarks: hp(j, ['remarks', 'incrementReason']),
      revision: int.tryParse(hp(j, ['revisionNumber', 'revision', 'version'], '0')) ?? 0,
      active: hp(j, ['isActive', 'active'], 'true').toLowerCase() != 'false',
      allowances: HrSalaryLine.listFrom(j['allowances']),
      otherEarnings: HrSalaryLine.listFrom(j['otherEarnings']),
      deductionItems: ded is List ? HrSalaryLine.listFrom(ded) : [if (hn(j, ['totalDeductions', 'deductions']) > 0) HrSalaryLine('Deductions', hn(j, ['totalDeductions', 'deductions']))],
    )
      ..employeeId = j['employeeId'] is Map ? hp(j, ['employeeId.id', 'employeeId._id']) : hp(j, ['employeeId', 'employee.id'])
      ..isIncrement = hp(j, ['isIncrement'], 'false') == 'true' || hn(j, ['incrementAmount']) > 0
      ..incrementAmount = hn(j, ['incrementAmount'])
      ..incrementPercent = hn(j, ['incrementPercentage', 'incrementPercent'])
      ..previousGross = hn(j, ['previousGross', 'previousSalary', 'previousGrossSalary'])
      ..createdBy = hp(j, ['createdBy.name', 'createdBy.fullName', 'createdByName', 'createdBy.username', 'createdBy']);
  }

  /// SalaryRevisionRequest
  Map<String, dynamic> toJson() => {
    'employeeId': employeeId,
    'effectiveFrom': effectiveFrom.length >= 10 ? effectiveFrom.substring(0, 10) : effectiveFrom,
    'basicSalary': basic,
    'hra': hra,
    'allowances': [for (final x in allowances) if (x.name.trim().isNotEmpty && x.amount > 0) x.toJson()],
    'otherEarnings': [for (final x in otherEarnings) if (x.name.trim().isNotEmpty && x.amount > 0) x.toJson()],
    'deductions': [for (final x in deductionItems) if (x.name.trim().isNotEmpty && x.amount > 0) x.toJson()],
    'remarks': remarks,
  };
  static double _sum(List<HrSalaryLine> l) => l.fold(0.0, (a, x) => a + x.amount);
  double get gross => basic + hra + _sum(allowances) + _sum(otherEarnings);
  double get deductions => _sum(deductionItems);
  double get net => gross - deductions;
}

class HrPayslip {
  String id, employeeName, employeeCode, department, status;
  String payrollId = '', employeeId = '', site = '', remarks = '', paymentMode = '', transactionRef = '';
  double lopDays = 0, halfDayDed = 0, absentDed = 0, otherDed = 0, otHours = 0;
  int month, year;
  double paidDays, workingDays, gross, deductions, net, overtime;
  DateTime? paidOn;
  HrPayslip({
    this.id = '',
    required this.employeeName,
    required this.employeeCode,
    required this.month,
    required this.year,
    this.department = '',
    this.status = 'Generated',
    this.paidDays = 0,
    this.workingDays = 0,
    this.gross = 0,
    this.deductions = 0,
    this.net = 0,
    this.overtime = 0,
    this.paidOn,
  });
  factory HrPayslip.fromJson(Map<String, dynamic> j) => HrPayslip(
    id: hp(j, ['id', '_id']),
    employeeName: hEmpName(j),
    employeeCode: hEmpCode(j),
    department: hp(j, ['departmentName', 'employee.department.name', 'employee.department', 'department.name', 'department', 'employeeSnapshot.departmentName']),
    month: int.tryParse(hp(j, ['month'], '1')) ?? 1,
    year: int.tryParse(hp(j, ['year'], '${DateTime.now().year}')) ?? DateTime.now().year,
    status: hp(j, ['status'], 'Generated'),
    paidDays: hn(j, ['paidDays', 'payableDays', 'presentDays']),
    workingDays: hn(j, ['workingDays', 'totalDays', 'daysInMonth', 'totalDaysInMonth']),
    gross: hn(j, ['grossEarnings', 'gross', 'grossSalary', 'grossPay', 'totalEarnings']),
    deductions: hn(j, ['totalDeductions', 'deductions']),
    net: hn(j, ['netPayable', 'net', 'netSalary', 'netPay']),
    overtime: hn(j, ['overtimeAmount', 'overtime']),
    paidOn: hd(j, ['paidOn', 'paidAt', 'paymentDate', 'payment.paymentDate']),
  )
    ..payrollId = j['payrollId'] is Map ? hp(j, ['payrollId.id', 'payrollId._id']) : hp(j, ['payrollId', 'payroll.id', 'payrollRunId'])
    ..employeeId = j['employeeId'] is Map ? hp(j, ['employeeId.id', 'employeeId._id']) : hp(j, ['employeeId', 'employee.id', 'employee._id'])
    ..site = hp(j, ['siteName', 'site.name', 'employee.site.name', 'employeeSnapshot.siteName'])
    ..lopDays = hn(j, ['lopDays', 'absentDays', 'lossOfPayDays'])
    ..halfDayDed = hn(j, ['halfDayDeduction', 'halfDayDeductionAmount', 'deductionsBreakdown.halfDay'])
    ..absentDed = hn(j, ['absentDeduction', 'lopDeduction', 'absentLopDeduction', 'absentDeductionAmount', 'deductionsBreakdown.absent'])
    ..otherDed = hn(j, ['otherDeductions', 'structureDeductions', 'salaryDeductions', 'deductionsBreakdown.other'])
    ..otHours = hn(j, ['overtimeHours', 'otHours', 'approvedOvertimeHours'])
    ..remarks = hp(j, ['reviewRemarks', 'remarks'])
    ..paymentMode = hp(j, ['paymentMode', 'payment.paymentMode'])
    ..transactionRef = hp(j, ['transactionRef', 'payment.transactionRef']);
}

class HrPayrollRun {
  String id = '';
  int month, year, employees;
  double gross, net;
  String status;
  DateTime? processedOn;
  HrPayrollRun({required this.month, required this.year, this.employees = 0, this.gross = 0, this.net = 0, this.status = 'Processed', this.processedOn});
  factory HrPayrollRun.fromJson(Map<String, dynamic> j) => HrPayrollRun(
    month: int.tryParse(hp(j, ['month'], '1')) ?? 1,
    year: int.tryParse(hp(j, ['year'], '2026')) ?? 2026,
    employees: j['payslips'] is List ? (j['payslips'] as List).length : (int.tryParse(hp(j, ['employeeCount', 'totalEmployees', '_count.payslips', 'employees', 'count'], '0')) ?? 0),
    gross: hn(j, ['totalGross', 'grossTotal', 'gross']),
    net: hn(j, ['totalNet', 'netTotal', 'net']),
    status: hp(j, ['status'], 'Processed'),
    processedOn: hd(j, ['generatedAt', 'processedOn', 'createdAt']),
  )..id = hp(j, ['id', '_id']);
}

class HrActivity {
  String action, by;
  DateTime? at;
  HrActivity({required this.action, this.by = '', this.at});
  factory HrActivity.fromJson(Map<String, dynamic> j) => HrActivity(
    action: hp(j, ['action', 'event', 'type', 'description']),
    by: hp(j, ['actor.employeeCode', 'actor.username', 'actor.name', 'actorCode', 'user.username', 'user.name', 'userCode', 'by']),
    at: hd(j, ['createdAt', 'at', 'timestamp']),
  );
}

class HrDepartment {
  String id, name, code, description;
  bool isActive;
  List<HrEmployee> staff;
  HrDepartment({this.id = '', required this.name, this.code = '', this.description = '', this.isActive = true, this.staff = const []});
  factory HrDepartment.fromJson(Map<String, dynamic> j) => HrDepartment(
    id: hp(j, ['id', '_id']),
    name: hp(j, ['name', 'title']),
    code: hp(j, ['code']),
    description: hp(j, ['description']),
    isActive: hp(j, ['isActive', 'active'], 'true') != 'false',
  );
  /// DepartmentRequest {name, code, description?, headEmployeeId?, isActive}
  Map<String, dynamic> toJson() => {'name': name, 'code': code, if (description.isNotEmpty) 'description': description, 'isActive': isActive};
}

/// Result + whether it came from demo data.
class HrResult<T> {
  final List<T> items;
  final bool demo;
  const HrResult(this.items, this.demo);
}
