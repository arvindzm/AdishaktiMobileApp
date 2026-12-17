import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import '../../admin_plot_services/booking_service.dart';
import '../../core/storage/session_storage.dart';
import '../admin/common/widgets/admin_drawer.dart';
import '../admin/hrms/hrms_api.dart';
import 'live_camera_dialog.dart';

// ═══════════════════════════════════════════════════════════════════
//  EMPLOYEE  →  MY ATTENDANCE
//  Selfie + GPS check-in / check-out · today card · month stats · calendar
//  Backend: tries the attendance API; until it exists, punches are kept
//  on this phone (orange banner) so the screen still works.
// ═══════════════════════════════════════════════════════════════════

/// One day of attendance
class AttendanceDay {
  final DateTime date;
  DateTime? checkIn;
  DateTime? checkOut;
  String inPhoto; // data:image/jpeg;base64,... or URL
  String outPhoto;
  double? inLat, inLng, outLat, outLng;
  String status; // from backend (Present / Half-Day / Absent / Leave …) or '' -> derived
  String inPhotoId = '', outPhotoId = ''; // selfie file ids → GET my-attendance/photo/{id}
  String inAddress = '', outAddress = '';
  String leaveInfo = ''; // "Paid Leave • Approved • reason" when an approved leave covers this day
  Map? raw; // the server record (for the "Server data" button)
  AttendanceDay(this.date,
      {this.checkIn, this.checkOut, this.inPhoto = '', this.outPhoto = '', this.inLat, this.inLng, this.outLat, this.outLng, this.status = ''});

  /// Every leaf of a JSON map as "a.b.c" → value
  static void _leaves(dynamic v, String path, Map<String, dynamic> out) {
    if (v is Map) {
      v.forEach((k, x) => _leaves(x, path.isEmpty ? '$k' : '$path.$k', out));
    } else if (v is List) {
      for (var i = 0; i < v.length && i < 10; i++) {
        _leaves(v[i], '$path.$i', out);
      }
    } else if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
      out[path] = v;
    }
  }

  /// Fill selfie ids, GPS and address from any field name the server uses.
  void _deepFill(Map m) {
    final h = HrAttendance.fromJson(Map<String, dynamic>.from(m));
    if (inPhotoId.isEmpty) inPhotoId = h.inPhotoId;
    if (outPhotoId.isEmpty) outPhotoId = h.outPhotoId;
    if (inPhoto.isEmpty) inPhoto = h.inPhoto;
    if (outPhoto.isEmpty) outPhoto = h.outPhoto;
    if (inAddress.isEmpty) inAddress = h.inAddress;
    if (outAddress.isEmpty) outAddress = h.outAddress;
    inLat ??= h.inLat;
    inLng ??= h.inLng;
    outLat ??= h.outLat;
    outLng ??= h.outLng;
    final all = <String, dynamic>{};
    _leaves(m, '', all);
    for (final e in all.entries) {
      final k = e.key.toLowerCase();
      if (k.contains('site.') || k.contains('employee.') || k.contains('department.') || k.contains('user.')) continue;
      final v = '${e.value}'.trim();
      final isOut = k.contains('out');
      final isPhoto = k.contains('photo') || k.contains('selfie') || k.contains('image');
      if (isPhoto && (k.endsWith('id') || k.endsWith('fileid')) && !k.contains('employee')) {
        if (isOut) {
          if (outPhotoId.isEmpty) outPhotoId = v;
        } else if (inPhotoId.isEmpty) {
          inPhotoId = v;
        }
      } else if (isPhoto && (k.endsWith('url') || k.endsWith('path')) && v.isNotEmpty) {
        if (isOut) {
          if (outPhoto.isEmpty) outPhoto = v;
        } else if (inPhoto.isEmpty) {
          inPhoto = v;
        }
      } else if (k.endsWith('latitude') || k.endsWith('.lat') || k.endsWith('lat') && !k.endsWith('format')) {
        final d = double.tryParse(v);
        if (d == null) continue;
        if (isOut) {
          outLat ??= d;
        } else {
          inLat ??= d;
        }
      } else if (k.endsWith('longitude') || k.endsWith('lng') || k.endsWith('.lon')) {
        final d = double.tryParse(v);
        if (d == null) continue;
        if (isOut) {
          outLng ??= d;
        } else {
          inLng ??= d;
        }
      } else if (k.endsWith('address') || k.endsWith('locationaddress')) {
        if (isOut) {
          if (outAddress.isEmpty) outAddress = v;
        } else if (inAddress.isEmpty) {
          inAddress = v;
        }
      }
    }
    // a protected photo URL (…/photo/{id}) needs the login token → load it by id instead
    String idOf(String u) {
      final m = RegExp(r'(?:my-attendance|attendance)/photo/([^/?#]+)|files/([^/?#]+)$').firstMatch(u);
      return m == null ? '' : (m.group(1) ?? m.group(2) ?? '');
    }

    final ii = idOf(inPhoto), oi = idOf(outPhoto);
    if (ii.isNotEmpty) {
      inPhotoId = ii;
      inPhoto = '';
    }
    if (oi.isNotEmpty) {
      outPhotoId = oi;
      outPhoto = '';
    }
  }

  Duration get worked {
    if (checkIn == null) return Duration.zero;
    final end = checkOut ?? (_isToday(date) ? DateTime.now() : checkIn!);
    final d = end.difference(checkIn!);
    return d.isNegative ? Duration.zero : d;
  }

  /// Fill anything the server did not send from the copy saved on this phone.
  AttendanceDay fillFrom(AttendanceDay? o) {
    if (o == null) return this;
    checkIn ??= o.checkIn;
    checkOut ??= o.checkOut;
    if (inPhoto.isEmpty && inPhotoId.isEmpty) inPhoto = o.inPhoto;
    if (outPhoto.isEmpty && outPhotoId.isEmpty) outPhoto = o.outPhoto;
    inLat ??= o.inLat;
    inLng ??= o.inLng;
    outLat ??= o.outLat;
    outLng ??= o.outLng;
    return this;
  }

  bool get late => checkIn != null && (checkIn!.hour > 10 || (checkIn!.hour == 10 && checkIn!.minute > 15));

  Map<String, dynamic> toJson() => {
    'date': _ymd(date),
    'checkIn': checkIn?.toIso8601String(),
    'checkOut': checkOut?.toIso8601String(),
    'inPhoto': inPhoto,
    'outPhoto': outPhoto,
    'inLat': inLat,
    'inLng': inLng,
    'outLat': outLat,
    'outLng': outLng,
    'status': status,
  };

  static AttendanceDay? fromJson(Map m) {
    String s(List<String> k) {
      for (final x in k) {
        final v = m[x];
        if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') return '$v'.trim();
      }
      return '';
    }

    double? n(List<String> k) => double.tryParse(s(k));
    final d = DateTime.tryParse(s(['workDate', 'date', 'attendanceDate', 'day', 'createdAt']));
    if (d == null) return null;
    Map sub(List<String> k) {
      for (final x in k) {
        if (m[x] is Map) return m[x] as Map;
      }
      return const {};
    }

    final inMap = sub(['checkIn', 'punchIn', 'in', 'checkInDetails', 'punchInDetails']);
    final outMap = sub(['checkOut', 'punchOut', 'out', 'checkOutDetails', 'punchOutDetails']);
    final day = DateTime(d.toLocal().year, d.toLocal().month, d.toLocal().day);
    DateTime? t(Map sub, List<String> k) {
      for (final x in k) {
        final v = sub[x] ?? m[x];
        if (v is String && v.trim().isNotEmpty) {
          final p = DateTime.tryParse(v.trim());
          if (p != null) return p.toLocal();
          // time only, e.g. "09:42" or "09:42:10" or "9:42 AM"
          final mm = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([AaPp][Mm])?$').firstMatch(v.trim());
          if (mm != null) {
            var h = int.parse(mm.group(1)!);
            final ap = (mm.group(3) ?? '').toUpperCase();
            if (ap == 'PM' && h < 12) h += 12;
            if (ap == 'AM' && h == 12) h = 0;
            return DateTime(day.year, day.month, day.day, h, int.parse(mm.group(2)!));
          }
        }
      }
      return null;
    }

    String photo(Map sub, List<String> k) {
      for (final x in k) {
        var v = sub[x] ?? m[x];
        if (v is Map) v = v['url'] ?? v['path'] ?? v['fileUrl'] ?? v['secureUrl'] ?? v['location'];
        if (v is String && v.trim().isNotEmpty && v != 'null') return v.trim();
      }
      return '';
    }

    double? num(Map sub, List<String> subKeys, List<String> topKeys) {
      for (final x in subKeys) {
        final v = double.tryParse('${sub[x] ?? ''}');
        if (v != null) return v;
      }
      final loc = sub['location'];
      if (loc is Map) {
        for (final x in subKeys) {
          final v = double.tryParse('${loc[x] ?? ''}');
          if (v != null) return v;
        }
      }
      return n(topKeys);
    }

    const inPhotoKeys = ['photo', 'photoUrl', 'selfie', 'selfieUrl', 'image', 'imageUrl', 'photoFile', 'file',
      'checkInPhoto', 'checkInPhotoUrl', 'checkInPhotoFile', 'checkInSelfie', 'punchInPhoto', 'inPhoto', 'selfieIn'];
    const outPhotoKeys = ['photo', 'photoUrl', 'selfie', 'selfieUrl', 'image', 'imageUrl', 'photoFile', 'file',
      'checkOutPhoto', 'checkOutPhotoUrl', 'checkOutPhotoFile', 'checkOutSelfie', 'punchOutPhoto', 'outPhoto', 'selfieOut'];

    return AttendanceDay(
      day,
      checkIn: t(inMap, ['time', 'at', 'timestamp', 'checkInTime', 'checkInAt', 'punchInTime', 'punchInAt', 'checkIn', 'punchIn', 'inTime', 'firstIn']),
      checkOut: t(outMap, ['time', 'at', 'timestamp', 'checkOutTime', 'checkOutAt', 'punchOutTime', 'punchOutAt', 'checkOut', 'punchOut', 'outTime', 'lastOut']),
      inPhoto: photo(inMap, inPhotoKeys),
      outPhoto: photo(outMap, outPhotoKeys),
      inLat: num(inMap, ['latitude', 'lat'], ['inLat', 'checkInLat', 'checkInLatitude', 'punchInLatitude']),
      inLng: num(inMap, ['longitude', 'lng', 'lon'], ['inLng', 'checkInLng', 'checkInLongitude', 'punchInLongitude']),
      outLat: num(outMap, ['latitude', 'lat'], ['outLat', 'checkOutLat', 'checkOutLatitude', 'punchOutLatitude']),
      outLng: num(outMap, ['longitude', 'lng', 'lon'], ['outLng', 'checkOutLng', 'checkOutLongitude', 'punchOutLongitude']),
      status: s(['status', 'attendanceStatus', 'dayStatus']),
    )
      .._deepFill(m)
      ..raw = m;
  }
}

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
bool _isToday(DateTime d) {
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

/// Day badge used in the calendar
enum DayMark { present, late, halfDay, absent, leave, weekOff, holiday, future, none }

/// Attendance API + local fallback (same pattern as other services)
class EmployeeAttendanceService {
  static bool lastWasLocal = false;
  static String get _base => 'http://${BookingService.serverIp}:5000/api';

  // ═══ HRMS attendance API (from backend developer) ═══
  static const hrmsPhoto = '/my-attendance/photo'; // POST multipart: file -> data.id
  static const hrmsCheckIn = '/my-attendance/check-in'; // POST {latitude, longitude, accuracy, locationAddress?, photoFileId}
  static const hrmsCheckOut = '/my-attendance/check-out'; // POST same body
  static const hrmsMyAttendance = '/my-attendance'; // GET ?month&year (list)

  /// Base URLs tried for HRMS routes (…/api/v1, …/api/v1/hrms, …/v1/hrms).
  static List<String> get _hrmsBases => HrmsApi.prefixes;
  static String? _hrmsBase; // remembered once one works

  static String _serverMsg(DioException e, String fallback) {
    final d = e.response?.data;
    final m = d is Map ? (d['message'] ?? d['error'] ?? '').toString() : '';
    return m.isNotEmpty ? m : '$fallback (${e.response?.statusCode ?? 'no response'})';
  }

  /// POST to an HRMS route; tries each base until one is not 404.
  /// Returns null if the route does not exist on any base.
  static Future<Response?> _hrmsPost(String path, Object data) async {
    final bases = [if (_hrmsBase != null) _hrmsBase!, ..._hrmsBases.where((b) => b != _hrmsBase)];
    for (final b in bases) {
      try {
        final r = await _dio.post('$b$path', data: data, options: await _opts());
        _hrmsBase = b;
        return r;
      } on DioException catch (e) {
        final c = e.response?.statusCode;
        if (c == 404 || c == 405) continue;
        if (e.response == null) throw Exception('Could not reach the server. Please check your connection.');
        rethrow;
      }
    }
    return null;
  }

  /// 1) upload selfie  2) check-in / check-out with photoFileId + GPS.
  /// Returns the server message, or null when the HRMS API is not on this server.
  static Future<String?> _hrmsPunch({required bool checkIn, required Uint8List bytes, double? lat, double? lng, double? accuracy, String address = ''}) async {
    if (bytes.length > 5 * 1024 * 1024) throw Exception('Selfie must be 5 MB or smaller');
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: 'attendance_selfie.jpg', contentType: DioMediaType('image', 'jpeg')),
    });
    Response? up;
    try {
      up = await _hrmsPost(hrmsPhoto, form);
    } on DioException catch (e) {
      throw Exception(_serverMsg(e, 'Selfie upload failed'));
    }
    if (up == null) return null; // HRMS API not available
    final data = up.data is Map ? up.data['data'] : null;
    final photoId = (data is Map ? (data['id'] ?? data['_id']) : null)?.toString() ?? '';
    if (photoId.isEmpty) throw Exception('Photo ID missing from server response');
    if (lat == null || lng == null) throw Exception('Location is required. Please turn on GPS and try again.');

    try {
      final r = await _hrmsPost(checkIn ? hrmsCheckIn : hrmsCheckOut, {
        // MyAttendancePunchRequest {latitude, longitude, accuracy, locationAddress?, photoFileId}
        'latitude': lat,
        'longitude': lng,
        'accuracy': accuracy ?? 0,
        if (address.isNotEmpty) 'locationAddress': address,
        'photoFileId': photoId,
      });
      if (r == null) throw Exception('Check-${checkIn ? 'in' : 'out'} route not found on the server');
      final m = r.data is Map ? (r.data['message'] ?? '').toString() : '';
      return m.isNotEmpty ? m : (checkIn ? 'Punch In successful' : 'Punch Out successful');
    } on DioException catch (e) {
      throw Exception(_serverMsg(e, checkIn ? 'Check-in failed' : 'Check-out failed'));
    }
  }
  static final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6), receiveTimeout: const Duration(seconds: 40)));

  static Future<Options> _opts() async {
    final t = (await SessionStorage.getToken()) ?? '';
    return Options(headers: {'Accept': 'application/json', if (t.isNotEmpty) 'Authorization': 'Bearer $t'});
  }

  static Future<String> _me() async => ((await SessionStorage.getUserId()) ?? 'me').trim().toUpperCase();
  static Future<String> _key() async => 'emp_attendance_${await _me()}';

  static Future<Map<String, AttendanceDay>> _local() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(await _key());
    final out = <String, AttendanceDay>{};
    if (raw == null) return out;
    try {
      for (final e in (jsonDecode(raw) as List).whereType<Map>()) {
        final d = AttendanceDay.fromJson(e);
        if (d != null) out[_ymd(d.date)] = d;
      }
    } catch (_) {}
    return out;
  }

  static Future<void> _saveLocal(Map<String, AttendanceDay> m) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(await _key(), jsonEncode(m.values.map((e) => e.toJson()).toList()));
  }

  static List _list(dynamic d) {
    if (d is List) return d;
    if (d is Map) {
      for (final k in ['data', 'records', 'attendance', 'rows', 'items', 'days']) {
        if (d[k] is List) return d[k] as List;
        if (d[k] is Map) {
          final x = _list(d[k]);
          if (x.isNotEmpty) return x;
        }
      }
    }
    return const [];
  }

  /// Month records (backend first, then this phone)
  static Future<Map<String, AttendanceDay>> month(int year, int month) async {
    final q = {'month': month, 'year': year};
    for (final b in _hrmsBases) {
      try {
        final r = await _dio.get('$b$hrmsMyAttendance', queryParameters: q, options: await _opts());
        final out = <String, AttendanceDay>{};
        for (final e in _list(r.data).whereType<Map>()) {
          final d = AttendanceDay.fromJson(e);
          if (d != null) out[_ymd(d.date)] = d;
        }
        _hrmsBase = b;
        lastWasLocal = false;
        return await _withLocal(out, year, month);
      } on DioException catch (e) {
        debugPrint('[ATTENDANCE] GET $b$hrmsMyAttendance -> ${e.response?.statusCode}');
      }
    }
    for (final path in ['/attendance/me', '/attendance/my', '/employee-attendance/me', '/attendance']) {
      try {
        final r = await _dio.get('$_base$path', queryParameters: q, options: await _opts());
        final out = <String, AttendanceDay>{};
        for (final e in _list(r.data).whereType<Map>()) {
          final d = AttendanceDay.fromJson(e);
          if (d != null) out[_ymd(d.date)] = d;
        }
        lastWasLocal = false;
        return await _withLocal(out, year, month);
      } on DioException catch (e) {
        final c = e.response?.statusCode;
        if (c == 404 || c == 405 || e.response == null) continue;
        debugPrint('[ATTENDANCE] $path -> $c');
        continue;
      }
    }
    lastWasLocal = true;
    final all = await _local();
    return {
      for (final e in all.entries)
        if (e.value.date.year == year && e.value.date.month == month) e.key: e.value
    };
  }

  /// Server days + punch details saved on this phone (photo, time, GPS),
  /// so tapping a day always shows the selfie and location.
  static Future<Map<String, AttendanceDay>> _withLocal(Map<String, AttendanceDay> server, int year, int month) async {
    final local = await _local();
    for (final e in local.entries) {
      if (e.value.date.year != year || e.value.date.month != month) continue;
      final s = server[e.key];
      server[e.key] = s == null ? e.value : s.fillFrom(e.value);
    }
    for (final d in server.values) {
      d.inPhoto = _fullUrl(d.inPhoto);
      d.outPhoto = _fullUrl(d.outPhoto);
    }
    return server;
  }

  /// Relative upload path -> full server URL
  static String _fullUrl(String p) {
    if (p.isEmpty || p.startsWith('data:') || p.startsWith('http')) return p;
    if (!p.contains('/') && !p.contains('.')) return ''; // only a file id, no picture
    return 'http://${BookingService.serverIp}:5000${p.startsWith('/') ? '' : '/'}$p';
  }

  /// Keep this punch on the phone too (time + selfie + GPS) for the day details.
  static Future<void> _remember(bool checkIn, DateTime now, String photo, double? lat, double? lng) async {
    final all = await _local();
    final k = _ymd(now);
    final d = all[k] ?? AttendanceDay(DateTime(now.year, now.month, now.day));
    if (checkIn) {
      d.checkIn = now;
      d.inPhoto = photo;
      d.inLat = lat;
      d.inLng = lng;
    } else {
      d.checkOut = now;
      d.outPhoto = photo;
      d.outLat = lat;
      d.outLng = lng;
    }
    all[k] = d;
    await _saveLocal(all);
  }

  /// Check-in / check-out. Returns message.
  static Future<String> punch({required bool checkIn, required String photo, double? lat, double? lng, double? accuracy, String address = ''}) async {
    final now = DateTime.now();
    // 1) Real HRMS API (selfie upload + check-in/out)
    final bytes = base64Decode(photo.split(',').last);
    final hrms = await _hrmsPunch(checkIn: checkIn, bytes: bytes, lat: lat, lng: lng, accuracy: accuracy, address: address);
    if (hrms != null) {
      lastWasLocal = false;
      await _remember(checkIn, now, photo, lat, lng);
      return hrms;
    }
    final body = {
      'type': checkIn ? 'check-in' : 'check-out',
      'time': now.toIso8601String(),
      'date': _ymd(now),
      'photo': photo,
      'selfie': photo,
      'latitude': lat,
      'longitude': lng,
      'address': address,
    };
    final paths = checkIn ? ['/attendance/check-in', '/attendance/checkin', '/attendance/punch-in'] : ['/attendance/check-out', '/attendance/checkout', '/attendance/punch-out'];
    for (final path in paths) {
      try {
        final r = await _dio.post('$_base$path', data: body, options: await _opts());
        lastWasLocal = false;
        await _remember(checkIn, now, photo, lat, lng);
        final m = r.data is Map ? (r.data['message'] ?? '').toString() : '';
        return m.isNotEmpty ? m : (checkIn ? 'Punch In successful' : 'Punch Out successful');
      } on DioException catch (e) {
        final c = e.response?.statusCode;
        if (c == 404 || c == 405 || e.response == null) continue;
        final m = e.response?.data is Map ? (e.response!.data['message'] ?? '').toString() : '';
        throw Exception(m.isNotEmpty ? m : 'Request failed ($c)');
      }
    }
    // backend route not ready -> keep on this phone
    lastWasLocal = true;
    await _remember(checkIn, now, photo, lat, lng);
    return checkIn ? 'Punch In saved on this phone' : 'Punch Out saved on this phone';
  }

  /// Attendance regularization request (galat / chhooti hui attendance theek karwane ke liye)
  static Future<String> requestRegularization({required DateTime date, required String reason, String inTime = '', String outTime = '', String requestedStatus = 'Present'}) async {
    // POST my-attendance/regularize — times in UTC ISO-8601, date as YYYY-MM-DD
    String? iso(String hhmm) {
      final m = RegExp(r'(\d{1,2})[:.](\d{2})\s*([AaPp][Mm])?').firstMatch(hhmm.trim());
      if (m == null) return null;
      var h = int.parse(m.group(1)!);
      final ap = (m.group(3) ?? '').toUpperCase();
      if (ap == 'PM' && h < 12) h += 12;
      if (ap == 'AM' && h == 12) h = 0;
      return DateTime(date.year, date.month, date.day, h, int.parse(m.group(2)!)).toUtc().toIso8601String();
    }

    // AttendanceRegularizationRequest {workDate, requestedCheckInAt?, requestedCheckOutAt?, requestedStatus, reason}
    final body = {
      'workDate': _ymd(date),
      if (iso(inTime) != null) 'requestedCheckInAt': iso(inTime),
      if (iso(outTime) != null) 'requestedCheckOutAt': iso(outTime),
      'requestedStatus': requestedStatus,
      'reason': reason,
    };
    try {
      final d = await HrmsApi.post(HrmsEndpoints.myRegularize, body);
      return HrmsApi.message(d, 'Regularization request sent to admin');
    } on HrmsOffline {
      throw Exception('Regularization is not available on the server yet. Please contact your admin.');
    }
  }

  /// Approved leaves (GET my-leaves) are shown on the calendar as Leave.
  static Future<void> applyLeaves(Map<String, AttendanceDay> days, int year, int month) async {
    try {
      final o = HrmsApi.obj(await HrmsApi.get(HrmsEndpoints.myLeaves, {'year': year}));
      final leaves = HrmsApi.list(o['leaves'] ?? o['applications'] ?? o['leaveApplications'] ?? o['items'] ?? o).map(HrLeave.fromJson);
      for (final l in leaves) {
        if (!l.status.toLowerCase().contains('approv')) continue;
        for (var d = DateTime(l.from.year, l.from.month, l.from.day); !d.isAfter(DateTime(l.to.year, l.to.month, l.to.day)); d = d.add(const Duration(days: 1))) {
          if (d.year != year || d.month != month) continue;
          final k = _ymd(d);
          final r = days[k] ?? AttendanceDay(d);
          r.leaveInfo = '${l.leaveType}${l.days == 1 && l.from == l.to ? '' : ' (${_ymd(l.from)} to ${_ymd(l.to)})'}${l.reason.isEmpty ? '' : '\nReason: ${l.reason}'}${l.remarks.isEmpty ? '' : '\nRemarks: ${l.remarks}'}';
          if (r.checkIn == null) r.status = 'Leave';
          days[k] = r;
        }
      }
    } catch (_) {
      // leaves not reachable → calendar shows attendance only
    }
  }

  /// Day mark rules (used when backend does not send a status)
  static DayMark mark(DateTime day, AttendanceDay? r) {
    final today = DateTime.now();
    final d0 = DateTime(day.year, day.month, day.day);
    final t0 = DateTime(today.year, today.month, today.day);
    final s = (r?.status ?? '').toLowerCase();
    if (s.contains('leave')) return DayMark.leave;
    if (s.contains('holiday')) return DayMark.holiday;
    if (s.contains('half')) return DayMark.halfDay;
    if (s.contains('absent')) return DayMark.absent;
    if (s.contains('late')) return DayMark.late;
    if (s.contains('present')) return DayMark.present;
    if (r?.checkIn != null) {
      final h = r!.worked.inMinutes / 60;
      if (r.checkOut != null && h < 4.5) return DayMark.halfDay;
      return r.late ? DayMark.late : DayMark.present;
    }
    if (day.weekday == DateTime.sunday) return DayMark.weekOff;
    if (d0.isAfter(t0)) return DayMark.future;
    if (d0 == t0) return DayMark.none;
    return DayMark.absent;
  }
}

// ═══════════════════════ SCREEN ═══════════════════════
class EmployeeAttendanceScreen extends StatefulWidget {
  const EmployeeAttendanceScreen({super.key});

  @override
  State<EmployeeAttendanceScreen> createState() => _EmployeeAttendanceScreenState();
}

class _EmployeeAttendanceScreenState extends State<EmployeeAttendanceScreen> {
  static const _maroon = BkUi.maroon;
  static const _deep = BkUi.deep;
  static const _gold = BkUi.gold;
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  DateTime _view = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, AttendanceDay> _days = {};
  bool _loading = true;
  bool _busy = false;
  bool _local = false;
  Timer? _clock;
  DateTime _now = DateTime.now();

  // Live GPS (screen khulte hi)
  Position? _gps;
  DateTime? _gpsAt;
  String _gpsError = '';
  bool _gpsLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
    _refreshGps();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await EmployeeAttendanceService.month(_view.year, _view.month);
      if (!EmployeeAttendanceService.lastWasLocal) await EmployeeAttendanceService.applyLeaves(d, _view.year, _view.month);
      if (!mounted) return;
      setState(() {
        _days = d;
        _local = EmployeeAttendanceService.lastWasLocal;
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  AttendanceDay? get _today => _days[_ymd(DateTime.now())];

  // ───────── capture flow: camera -> location -> confirm ─────────
  Future<void> _capture({required bool checkIn}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Web / desktop: live camera preview in the app.
      // Android / iOS: phone's own camera app (front camera).
      Uint8List? bytes;
      if (kIsWeb) {
        bytes = await showLiveCameraDialog(context);
      } else {
        XFile? shot;
        try {
          shot = await ImagePicker().pickImage(
            source: ImageSource.camera,
            preferredCameraDevice: CameraDevice.front,
            imageQuality: 55,
            maxWidth: 720,
          );
        } catch (e) {
          final m = e.toString().toLowerCase();
          throw Exception(m.contains('denied') || m.contains('permission')
              ? 'Camera permission is denied. Please allow Camera in Settings > Apps > adi_shakti_app > Permissions.'
              : 'Could not open the camera. Please check your camera and try again.');
        }
        bytes = shot == null ? null : await shot.readAsBytes();
      }
      if (bytes == null) {
        if (mounted) BkUi.toast(context, 'No photo was captured. A selfie is required to mark attendance.', error: true);
        return;
      }
      final photo = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (!mounted) return;

      // location (best effort)
      Position? pos;
      String locError = '';
      try {
        // 2 minute se purani location nahi chalegi – nayi lo
        final fresh = _gps != null && _gpsAt != null && DateTime.now().difference(_gpsAt!).inMinutes < 2;
        pos = fresh ? _gps : await _location();
        if (!fresh && mounted) setState(() { _gps = pos; _gpsAt = DateTime.now(); });
      } catch (e) {
        locError = e.toString().replaceFirst('Exception: ', '');
      }
      if (!mounted) return;

      final ok = await _confirmSheet(checkIn: checkIn, bytes: bytes, pos: pos, locError: locError);
      if (ok != true) return;
      // place name (e.g. "Lucknow, Uttar Pradesh, India") for locationAddress
      var place = '';
      if (pos != null) place = await HrmsApi.placeName(pos.latitude, pos.longitude);
      final msg = await EmployeeAttendanceService.punch(
        checkIn: checkIn,
        photo: photo,
        lat: pos?.latitude,
        lng: pos?.longitude,
        accuracy: pos?.accuracy,
        address: pos == null ? '' : (place.isNotEmpty ? place : '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}'),
      );
      if (!mounted) return;
      BkUi.toast(context, msg);
      await _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshGps() async {
    if (_gpsLoading) return;
    setState(() {
      _gpsLoading = true;
      _gpsError = '';
    });
    try {
      final p = await _location();
      if (!mounted) return;
      setState(() {
        _gps = p;
        _gpsAt = DateTime.now();
      });
    } catch (e) {
      if (mounted) setState(() => _gpsError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  Future<Position> _location() async {
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Location (GPS) is off. Please turn it on.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      throw Exception('Location permission denied');
    }
    return Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
  }

  Future<bool?> _confirmSheet({required bool checkIn, required List<int> bytes, Position? pos, String locError = ''}) {
    final t = DateTime.now();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(ctx).padding.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 14),
          Text(checkIn ? 'Confirm Punch In' : 'Confirm Punch Out',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _maroon)),
          const SizedBox(height: 14),
          Center(
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _gold, width: 4),
                boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.memory(Uint8List.fromList(bytes), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          _infoRow(Icons.schedule_rounded, 'Time', '${_hm(t)} • ${t.day} ${_months[t.month - 1]} ${t.year}'),
          _infoRow(
            pos == null ? Icons.location_off_rounded : Icons.location_on_rounded,
            'Location',
            pos == null ? (locError.isEmpty ? 'Not available' : locError) : '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}  (±${pos.accuracy.toStringAsFixed(0)} m)',
            color: pos == null ? BkUi.red : BkUi.green,
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BkUi.slate,
                    side: const BorderSide(color: BkUi.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => Navigator.pop(ctx, false),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retake', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: BkUi.primaryButton(checkIn ? 'Punch In Now' : 'Punch Out Now', checkIn ? Icons.login_rounded : Icons.logout_rounded, false,
                      () => Navigator.pop(ctx, true),
                  color: checkIn ? BkUi.green : _maroon),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData i, String k, String v, {Color? color}) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      Icon(i, size: 18, color: color ?? _maroon),
      const SizedBox(width: 8),
      Text('$k  ', style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
      Expanded(child: Text(v, textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color ?? BkUi.ink))),
    ]),
  );

  static String _hm(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  static String _dur(Duration d) => '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';

  // ═════════════════════ UI ═════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'My Attendance', icon: Icons.fingerprint_rounded, portalLabel: 'EMPLOYEE'),
      body: RefreshIndicator(
        color: _maroon,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
          children: [
            _header(),
            _todayCard(),
            _verificationCard(),
            if (_local) _localBanner(),
            _policy(),
            _stats(),
            _calendarCard(),
          ],
        ),
      ),
    );
  }

  // ── "Mark Attendance" title + Request Regularization ──
  Widget _header() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Mark Attendance', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _maroon)),
          SizedBox(height: 2),
          Text('Capture a live photo and location to mark your attendance at the office.',
              style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w600)),
        ]),
      ),
      const SizedBox(width: 8),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: _maroon,
          side: BorderSide(color: _maroon.withValues(alpha: 0.3)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _regularizationSheet,
        icon: const Icon(Icons.edit_calendar_rounded, size: 16),
        label: const Text('Regularization', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
      ),
    ]),
  );

  // ── Attendance Verification (live GPS + checklist) ──
  Widget _verificationCard() {
    final gpsOk = _gps != null;
    Widget check(String t, bool ok, {bool loading = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        loading
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _maroon))
            : Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 17, color: ok ? BkUi.green : BkUi.slate),
        const SizedBox(width: 8),
        Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ok ? BkUi.ink : BkUi.slate)),
      ]),
    );
    Widget row(IconData i, String k, String v) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, size: 15, color: BkUi.slate),
        const SizedBox(width: 6),
        SizedBox(width: 92, child: Text(k, style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w600))),
        Expanded(child: Text(': $v', style: const TextStyle(fontSize: 12, color: BkUi.ink, fontWeight: FontWeight.w800))),
      ]),
    );
    final t = _now;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: BkUi.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(child: Text('Attendance Verification', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: BkUi.ink))),
          TextButton.icon(
            onPressed: _gpsLoading ? null : _refreshGps,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Refresh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            style: TextButton.styleFrom(foregroundColor: _maroon),
          ),
        ]),
        const SizedBox(height: 6),
        check('Camera ready to capture', true),
        check(_gpsLoading ? 'Getting GPS location…' : (gpsOk ? 'GPS captured' : 'GPS not captured'), gpsOk, loading: _gpsLoading),
        check('Time verified', true),
        check('Office location captured', gpsOk),
        const Divider(height: 18),
        row(Icons.event_rounded, 'Date', '${t.day.toString().padLeft(2, '0')} ${_months[t.month - 1].substring(0, 3)} ${t.year}'),
        row(Icons.schedule_rounded, 'Time', _hm(t)),
        row(Icons.apartment_rounded, 'Office / Site', 'Not Assigned (Contact Admin)'),
        row(Icons.my_location_rounded, 'Coordinates',
            gpsOk ? '${_gps!.latitude.toStringAsFixed(6)}°, ${_gps!.longitude.toStringAsFixed(6)}°' : (_gpsError.isEmpty ? '—' : _gpsError)),
        row(Icons.gps_fixed_rounded, 'Accuracy', gpsOk ? '${_gps!.accuracy.toStringAsFixed(0)} m' : '—'),
        const SizedBox(height: 4),
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: gpsOk ? const Color(0xFF3F5E78) : BkUi.red)),
          const SizedBox(width: 6),
          Text(gpsOk ? 'Auto GPS Location Active' : 'GPS is off – turn on location and tap Refresh',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: gpsOk ? const Color(0xFF3F5E78) : BkUi.red)),
        ]),
      ]),
    );
  }

  // ── Request Regularization sheet ──
  Future<void> _regularizationSheet() async {
    DateTime date = DateTime.now().subtract(const Duration(days: 1));
    final reason = TextEditingController();
    final inT = TextEditingController();
    final outT = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Request Regularization', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _maroon)),
            const SizedBox(height: 4),
            const Text('Send a request to your admin to correct a missed or wrong attendance entry.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: BkUi.slate)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: date,
                  firstDate: DateTime.now().subtract(const Duration(days: 60)),
                  lastDate: DateTime.now(),
                );
                if (d != null) setSheet(() => date = d);
              },
              icon: const Icon(Icons.event_rounded),
              label: Text('Date: ${date.day} ${_months[date.month - 1]} ${date.year}'),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: inT, decoration: const InputDecoration(labelText: 'Check-in (10:00 AM)', border: OutlineInputBorder()))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: outT, decoration: const InputDecoration(labelText: 'Check-out (06:00 PM)', border: OutlineInputBorder()))),
            ]),
            const SizedBox(height: 10),
            TextField(controller: reason, maxLines: 3, decoration: const InputDecoration(labelText: 'Reason *', border: OutlineInputBorder())),
            const SizedBox(height: 14),
            BkUi.primaryButton('Send Request', Icons.send_rounded, false, () {
              if (reason.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            }),
          ]),
        ),
      ),
    );
    if (ok != true) return;
    try {
      final msg = await EmployeeAttendanceService.requestRegularization(
          date: date, reason: reason.text.trim(), inTime: inT.text.trim(), outTime: outT.text.trim());
      if (mounted) BkUi.toast(context, msg);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  Widget _todayCard() {
    final r = _today;
    final checkedIn = r?.checkIn != null;
    final checkedOut = r?.checkOut != null;
    final status = !checkedIn ? 'Not punched in' : (checkedOut ? 'Day completed' : 'Working now');
    final statusColor = !checkedIn ? const Color(0xFFF0B4B4) : (checkedOut ? BkUi.goldLight : const Color(0xFFA8D5B8));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), _maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][_now.weekday - 1]}, ${_now.day} ${_months[_now.month - 1]}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(_hm(_now), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(status, style: TextStyle(color: statusColor, fontSize: 11.5, fontWeight: FontWeight.w900)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _punchBox('Punch In', r?.checkIn, r?.inPhoto ?? '', Icons.login_rounded),
          const SizedBox(width: 10),
          _punchBox('Punch Out', r?.checkOut, r?.outPhoto ?? '', Icons.logout_rounded),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 86,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Icon(Icons.timelapse_rounded, color: _gold, size: 18),
                FittedBox(child: Text(_dur(r?.worked ?? Duration.zero), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
                Text('Worked', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (checkedOut)
          Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(16)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified_rounded, color: Color(0xFFA8D5B8)),
              SizedBox(width: 8),
              Text("Today's attendance is complete", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          )
        else
          SizedBox(
            height: 58,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: checkedIn ? const Color(0xFFF1C9C9) : _gold,
                foregroundColor: _deep,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _busy || _loading ? null : () => _capture(checkIn: !checkedIn),
              icon: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: _deep))
                  : Icon(checkedIn ? Icons.logout_rounded : Icons.login_rounded, size: 24),
              label: Text(checkedIn ? 'Punch Out (Selfie + Location)' : 'Punch In (Selfie + Location)',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
            ),
          ),
      ]),
    );
  }

  Widget _punchBox(String label, DateTime? t, String photo, IconData icon) => Expanded(
    child: GestureDetector(
      onTap: photo.isEmpty ? null : () => _photoViewer(label, photo, t),
      child: Container(
        height: 86,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Icon(icon, color: _gold, size: 18),
            const Spacer(),
            if (photo.isNotEmpty) _thumb(photo, 22),
          ]),
          FittedBox(child: Text(t == null ? '--:--' : _hm(t), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w700)),
        ]),
      ),
    ),
  );

  Widget _thumb(String photo, double size) {
    Widget img;
    try {
      img = photo.startsWith('data:image')
          ? Image.memory(base64Decode(photo.split(',').last), fit: BoxFit.cover)
          : Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 14));
    } catch (_) {
      img = const Icon(Icons.person, size: 14);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _gold, width: 1.5), color: Colors.white),
      clipBehavior: Clip.antiAlias,
      child: img,
    );
  }

  void _photoViewer(String label, String photo, DateTime? t) => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$label Selfie', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _maroon)),
          if (t != null) Text(_hm(t), style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 240, height: 240, child: _thumbBig(photo))),
          const SizedBox(height: 12),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ]),
      ),
    ),
  );

  Widget _thumbBig(String photo) {
    try {
      return photo.startsWith('data:image')
          ? Image.memory(base64Decode(photo.split(',').last), fit: BoxFit.cover)
          : Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 40));
    } catch (_) {
      return const Icon(Icons.broken_image_outlined, size: 40);
    }
  }

  Widget _localBanner() => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF3E3B5))),
    child: const Row(children: [
      Icon(Icons.info_outline_rounded, color: Color(0xFFB7832F), size: 20),
      SizedBox(width: 8),
      Expanded(
        child: Text('Attendance API is not available on the server yet – punches are being saved on this device.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF8A6420), fontWeight: FontWeight.w700)),
      ),
    ]),
  );

  Widget _policy() => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
    child: const Row(children: [
      Icon(Icons.shield_outlined, size: 18, color: BkUi.slate),
      SizedBox(width: 8),
      Expanded(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: 'Policy: ', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.ink)),
          TextSpan(text: 'Photo and location are captured only for attendance verification.'),
        ]), style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w600)),
      ),
    ]),
  );

  // ── month stats ──
  Widget _stats() {
    var present = 0, late = 0, half = 0, absent = 0;
    var worked = Duration.zero;
    final last = DateTime(_view.year, _view.month + 1, 0).day;
    for (var d = 1; d <= last; d++) {
      final day = DateTime(_view.year, _view.month, d);
      final r = _days[_ymd(day)];
      switch (EmployeeAttendanceService.mark(day, r)) {
        case DayMark.present:
          present++;
        case DayMark.late:
          present++;
          late++;
        case DayMark.halfDay:
          half++;
        case DayMark.absent:
          absent++;
        default:
          break;
      }
      if (r != null) worked += r.worked;
    }
    Widget tile(String k, String v, Color c, IconData i) => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: c, width: 4)),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, size: 17, color: c),
        const SizedBox(height: 6),
        Text(v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c)),
        Text(k, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w800)),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.15,
        children: [
          tile('PRESENT', '$present', BkUi.green, Icons.check_circle_rounded),
          tile('LATE MARKS', '$late', BkUi.goldDark, Icons.alarm_rounded),
          tile('HALF-DAY', '$half', BkUi.blue, Icons.contrast_rounded),
          tile('ABSENT', '$absent', BkUi.red, Icons.cancel_rounded),
          tile('WORK HOURS', '${worked.inHours}h', _maroon, Icons.timelapse_rounded),
          tile('LEAVES', '${_leaveCount()}', const Color(0xFF7A4A7E), Icons.beach_access_rounded),
        ],
      ),
    );
  }

  int _leaveCount() {
    var n = 0;
    final last = DateTime(_view.year, _view.month + 1, 0).day;
    for (var d = 1; d <= last; d++) {
      final day = DateTime(_view.year, _view.month, d);
      if (EmployeeAttendanceService.mark(day, _days[_ymd(day)]) == DayMark.leave) n++;
    }
    return n;
  }

  // ── calendar ──
  Widget _calendarCard() {
    final first = DateTime(_view.year, _view.month, 1);
    final days = DateTime(_view.year, _view.month + 1, 0).day;
    final lead = first.weekday % 7; // Sunday first
    final cells = <DateTime?>[...List.filled(lead, null), for (var d = 1; d <= days; d++) DateTime(_view.year, _view.month, d)];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BkUi.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(
            child: Text('My Monthly Attendance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
          ),
          _navBtn(Icons.chevron_left_rounded, () {
            setState(() => _view = DateTime(_view.year, _view.month - 1));
            _load();
          }),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('${_months[_view.month - 1].substring(0, 3)} ${_view.year}', style: const TextStyle(fontWeight: FontWeight.w900, color: _maroon)),
          ),
          _navBtn(Icons.chevron_right_rounded, () {
            setState(() => _view = DateTime(_view.year, _view.month + 1));
            _load();
          }),
        ]),
        const SizedBox(height: 4),
        const Text('Tap a day to see punch times and selfies', style: TextStyle(fontSize: 11.5, color: BkUi.slate, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 6, children: [
          _legend('P', 'Present', BkUi.green),
          _legend('L', 'Late', BkUi.goldDark),
          _legend('H', 'Half-Day', BkUi.blue),
          _legend('A', 'Absent', BkUi.red),
          _legend('LV', 'Leave', const Color(0xFF7A4A7E)),
          _legend('WO', 'Week Off', BkUi.slate),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          for (final w in const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
            Expanded(
              child: Center(
                child: Text(w, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: w == 'Sun' ? BkUi.red : BkUi.slate)),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        if (_loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: _maroon)))
        else
          for (var r = 0; r < cells.length; r += 7)
            Row(children: [for (var c = 0; c < 7; c++) Expanded(child: _dayCell(cells[r + c]))]),
      ]),
    );
  }

  Widget _navBtn(IconData i, VoidCallback onTap) => Material(
    color: BkUi.cream,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(borderRadius: BorderRadius.circular(10), onTap: onTap, child: SizedBox(width: 32, height: 32, child: Icon(i, color: _maroon))),
  );

  Widget _legend(String b, String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(5)),
      child: Text(b, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: c)),
    ),
    const SizedBox(width: 4),
    Text(t, style: const TextStyle(fontSize: 11, color: BkUi.slate, fontWeight: FontWeight.w700)),
  ]);

  (String, Color)? _markStyle(DayMark m) => switch (m) {
    DayMark.present => ('P', BkUi.green),
    DayMark.late => ('L', BkUi.goldDark),
    DayMark.halfDay => ('H', BkUi.blue),
    DayMark.absent => ('A', BkUi.red),
    DayMark.leave => ('LV', const Color(0xFF7A4A7E)),
    DayMark.weekOff => ('WO', BkUi.slate),
    DayMark.holiday => ('HL', BkUi.blue),
    _ => null,
  };

  Widget _dayCell(DateTime? d) {
    if (d == null) return const SizedBox(height: 54);
    final r = _days[_ymd(d)];
    final m = EmployeeAttendanceService.mark(d, r);
    final st = _markStyle(m);
    final today = _isToday(d);
    return GestureDetector(
      onTap: () => _dayDetails(d, r, m),
      child: Container(
        height: 54,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: st == null ? Colors.white : st.$2.withValues(alpha: m == DayMark.weekOff ? 0.05 : 0.09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: today ? _maroon : (st?.$2.withValues(alpha: 0.35) ?? BkUi.line), width: today ? 2 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${d.day}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: d.weekday == DateTime.sunday ? BkUi.red : BkUi.ink)),
          const SizedBox(height: 3),
          if (st != null)
            Text(st.$1, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: st.$2))
          else
            const SizedBox(height: 11),
        ]),
      ),
    );
  }

  void _dayDetails(DateTime d, AttendanceDay? r, DayMark m) {
    final st = _markStyle(m);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text('${d.day} ${_months[d.month - 1]} ${d.year}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.ink)),
              ),
              if (st != null) BkUi.pill(_markName(m), st.$2),
            ]),
            const SizedBox(height: 12),
            if ((r?.leaveInfo ?? '').isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF6EEF4), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF7A4A7E).withValues(alpha: 0.3))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.event_available_rounded, color: Color(0xFF7A4A7E), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Approved Leave', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF7A4A7E))),
                      const SizedBox(height: 2),
                      Text(r!.leaveInfo, style: const TextStyle(fontSize: 12.5, color: BkUi.ink, fontWeight: FontWeight.w600, height: 1.35)),
                    ]),
                  ),
                ]),
              ),
            if (r?.checkIn == null && (r?.leaveInfo ?? '').isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                    (m == DayMark.present || m == DayMark.late || m == DayMark.halfDay)
                        ? 'Marked ${_markName(m)}, but punch time, selfie and location were not received from the server for this day'
                        : 'No punch recorded for this day',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)),
              )
            else
              Row(children: [
                Expanded(child: _punchDetail('In', r!.checkIn, r.inPhoto, r.inPhotoId, r.inAddress, r.inLat, r.inLng)),
                const SizedBox(width: 10),
                Expanded(child: _punchDetail('Out', r.checkOut, r.outPhoto, r.outPhotoId, r.outAddress, r.outLat, r.outLng)),
              ]),
            if (r?.checkIn != null) ...[
              const SizedBox(height: 10),
              Center(child: Text('Worked: ${_dur(r!.worked)}', style: const TextStyle(fontWeight: FontWeight.w900, color: _maroon))),
            ],
            if (r?.raw != null)
              Center(
                child: TextButton.icon(
                  onPressed: () => _rawSheet(r!.raw!),
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('Server data'),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  static String _markName(DayMark m) => switch (m) {
    DayMark.present => 'Present',
    DayMark.late => 'Late',
    DayMark.halfDay => 'Half-Day',
    DayMark.absent => 'Absent',
    DayMark.leave => 'Leave',
    DayMark.weekOff => 'Week Off',
    DayMark.holiday => 'Holiday',
    _ => '',
  };

  void _rawSheet(Map raw) {
    final txt = const JsonEncoder.withIndent('  ').convert(raw);
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server data for this day'),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: SelectableText(txt, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)))),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
      ),
    );
  }

  /// Selfie: base64 / URL saved on the record, else downloaded by file id (with login token)
  Widget _selfie(String photo, String photoId, double size) {
    Widget empty() => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: BkUi.line)),
      child: const Icon(Icons.no_photography_outlined, color: BkUi.slate),
    );
    if (photo.isNotEmpty) return _thumb(photo, size);
    if (photoId.isEmpty) return empty();
    return FutureBuilder<Uint8List?>(
      future: HrmsApi.photoBytes(photoId),
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return SizedBox(width: size, height: size, child: const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: _maroon))));
        }
        final b = s.data;
        if (b == null || b.isEmpty) return empty();
        return ClipOval(child: SizedBox(width: size, height: size, child: Image.memory(b, fit: BoxFit.cover, errorBuilder: (_, __, ___) => empty())));
      },
    );
  }

  Future<void> _openSelfie(String k, String photo, String photoId, DateTime? t) async {
    if (photo.isNotEmpty) return _photoViewer('Punch $k', photo, t);
    final b = await HrmsApi.photoBytes(photoId);
    if (!mounted) return;
    if (b == null || b.isEmpty) return BkUi.toast(context, 'Could not load the selfie from the server.', error: true);
    _photoViewer('Punch $k', 'data:image/jpeg;base64,${base64Encode(b)}', t);
  }

  Widget _punchDetail(String k, DateTime? t, String photo, String photoId, String address, double? lat, double? lng) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      GestureDetector(
        onTap: photo.isEmpty && photoId.isEmpty ? null : () => _openSelfie(k, photo, photoId, t),
        child: _selfie(photo, photoId, 74),
      ),
      const SizedBox(height: 8),
      Text('Punch $k', style: const TextStyle(fontSize: 11, color: BkUi.slate, fontWeight: FontWeight.w800)),
      Text(t == null ? '--:--' : _hm(t), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.location_on_rounded, size: 13, color: lat != null && lng != null || address.isNotEmpty ? BkUi.green : BkUi.slate),
        const SizedBox(width: 3),
        Flexible(
          child: (address.isEmpty || HrmsApi.isCoords(address)) && lat != null && lng != null
              ? FutureBuilder<String>(
                  future: HrmsApi.placeName(lat, lng),
                  builder: (c, snap) => Text(
                      (snap.data ?? '').isNotEmpty ? snap.data! : (snap.connectionState == ConnectionState.done ? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}' : 'Finding place…'),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
                )
              : Text(
                  address.isNotEmpty ? address : (lat != null && lng != null ? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}' : 'No location'),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
        ),
      ]),
      if (lat != null && lng != null)
        Text('${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}', style: const TextStyle(fontSize: 9.5, color: BkUi.slate)),
    ]),
  );
}