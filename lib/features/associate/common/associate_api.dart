import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../admin_plot_services/booking_service.dart';
import '../../../core/storage/session_storage.dart';

/// ============================================================
///  ASSOCIATE PANEL – SAARE API LINK EK JAGAH
/// ============================================================
///  Backend developer jab API de, to sirf neeche wale path badlo.
///  Agar koi associate API abhi ready nahi hai (404 / error), to service
///  admin wali existing API (/bookings, /monthly-payouts/admin,
///  /associates/admin/advances, /associates, /level-associates) se sirf
///  logged-in associate ka data nikalti hai. Kuch na mile to khali list –
///  koi demo / dummy data nahi.
/// ============================================================
class AssociateEndpoints {
  // 18 Dec: real associate routes (from the associate API spec). Every service still falls back to the
  // older admin-route logic if one of these errors, so nothing breaks if a route is missing.
  // Business & Bookings
  static const bookings = '/bookings/associate'; // GET (self + team bookings)
  static const plotInventory = '/plots/inventory'; // GET
  static const businessReport = ''; // no report route in the spec -> calculated from bookings
  static const myCustomers = '/customers/my-customers'; // GET
  static const plotRequests = '/plot-requests/my'; // GET
  static const createPlotRequest = '/plot-requests'; // POST

  // Dashboard / profile
  static const dashboard = '/associates/me/dashboard'; // GET summary
  static const profile = '/associates/me/profile'; // PUT multipart
  static const password = '/associates/me/password'; // PUT currentPassword/newPassword/confirmPassword
  static const kyc = '/associates/me/kyc'; // GET, PUT multipart

  // Accounts & Payout
  static const payoutLedger = '/associates/me/ledger'; // GET
  static const payoutReports = '/associates/me/payout-report'; // GET
  static const advancePayments = '/associates/me/advances'; // GET
  static const payoutRequest = '/associates/me/payouts'; // POST {amount, remarks}; GET = my requests
  static const clubPerformance = '/club-performance/me'; // GET

  // Team
  static const teamDirect = '/associates/team/direct'; // GET
  static const teamDownline = '/associates/team/downline'; // GET
  static const teamRegister = '/associates/team/register'; // POST
  static String sponsor(String code) => '/associates/sponsor/${Uri.encodeComponent(code)}'; // GET
  static const binaryTree = ''; // no binary-tree route -> built from the sponsor tree

  // Notifications
  static const notifications = '/associates/me/notifications'; // GET
  static const notificationsReadAll = '/associates/me/notifications/read-all'; // PATCH
  static String notificationRead(String id) => '/associates/me/notifications/${Uri.encodeComponent(id)}/read'; // PATCH
}

/// Thrown (without any network call) when a screen asks for a route the backend doesn't have yet.
class ApiNotAvailable implements Exception {
  const ApiNotAvailable();
  @override
  String toString() => 'This feature is not available on the server yet.';
}

class AssociateApi {
  static String get baseUrl => 'http://${BookingService.serverIp}:5001/api';

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 20),
    headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
  ));

  static Future<Options> _options() async {
    final token = (await SessionStorage.getToken()) ?? '';
    return Options(headers: {if (token.isNotEmpty) 'Authorization': 'Bearer $token'});
  }

  /// Query se khali values hata deta hai; DateTime ko yyyy-MM-dd bana deta hai.
  static Map<String, dynamic> cleanQuery(Map<String, dynamic> q) {
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is DateTime) {
        out[k] = '${v.year.toString().padLeft(4, '0')}-${v.month.toString().padLeft(2, '0')}-${v.day.toString().padLeft(2, '0')}';
      } else if (v.toString().trim().isNotEmpty) {
        out[k] = v;
      }
    });
    return out;
  }

  static Future<dynamic> get(String path, {Map<String, dynamic> query = const {}}) async {
    if (path.isEmpty) throw const ApiNotAvailable(); // no network call for a route the backend doesn't have
    final res = await _dio.get('$baseUrl$path', queryParameters: cleanQuery(query), options: await _options());
    debugPrint('[ASSOCIATE API] GET $path -> ${res.statusCode} ${short(res.data)}');
    return _unwrap(res.data);
  }

  /// First ~600 chars of a response, for the console (to see the real field names).
  static String short(dynamic d) {
    final s = d is String ? d : jsonEncode(d);
    return s.length > 600 ? '${s.substring(0, 600)}…' : s;
  }

  /// GET /associates/me/dashboard – one shared answer for 30 s (dashboard cards + payout totals ask together).
  static (String, DateTime, Future<Map<String, dynamic>>)? _summary;

  static Future<Map<String, dynamic>> dashboardSummary({bool force = false}) async {
    final id = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    final c = _summary;
    if (!force && c != null && c.$1 == id && DateTime.now().difference(c.$2).inSeconds < 30) return c.$3;
    final f = get(AssociateEndpoints.dashboard).then((d) {
      debugPrint('[ASSOCIATE DASH] ${short(d)}');
      return objectOf(d);
    });
    _summary = (id, DateTime.now(), f);
    f.catchError((Object e) {
      debugPrint('[ASSOCIATE DASH] failed: $e');
      if (identical(_summary?.$3, f)) _summary = null;
      return const <String, dynamic>{};
    }).ignore();
    return f;
  }

  /// Number from the summary under any of [keys] – also looks one level down (summary/stats/team/business/...).
  /// null = not in the answer.
  static double? summaryNumber(Map<String, dynamic> d, List<String> keys) {
    final pools = <Map>[d];
    for (final v in d.values) {
      if (v is Map) pools.add(v);
    }
    for (final pool in pools) {
      for (final k in keys) {
        final v = pool[k];
        if (v == null || v is Map) continue;
        if (v is List) return v.length.toDouble();
        final n = double.tryParse(v.toString().replaceAll(RegExp(r'[^0-9.\-]'), ''));
        if (n != null) return n;
      }
    }
    return null;
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    if (path.isEmpty) throw const ApiNotAvailable();
    final res = await _dio.post('$baseUrl$path', data: body, options: await _options());
    debugPrint('[ASSOCIATE API] POST $path -> ${res.statusCode}');
    return _unwrap(res.data);
  }

  static Future<dynamic> put(String path, dynamic body) async {
    if (path.isEmpty) throw const ApiNotAvailable();
    final res = await _dio.put('$baseUrl$path', data: body, options: await _options());
    debugPrint('[ASSOCIATE API] PUT $path -> ${res.statusCode}');
    return _unwrap(res.data);
  }

  static Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    if (path.isEmpty) throw const ApiNotAvailable();
    final res = await _dio.patch('$baseUrl$path', data: body, options: await _options());
    debugPrint('[ASSOCIATE API] PATCH $path -> ${res.statusCode}');
    return _unwrap(res.data);
  }

  /// Clean, user-readable message from any error (server "message" first, never a raw stack).
  static String errorText(Object e, [String fallback = 'Something went wrong. Please try again.']) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map) {
        final m = (d['message'] ?? d['error'] ?? d['msg'] ?? '').toString().trim();
        if (m.isNotEmpty) return m;
      }
      final code = e.response?.statusCode;
      if (code == 401) return 'Session expired. Please log in again.';
      if (code == 403) return 'You do not have access to this.';
      if (code == 404) return 'This feature is not available on the server yet.';
      if (code == null) return 'Unable to connect to the server. Please check your network.';
      return fallback;
    }
    if (e is ApiNotAvailable) return e.toString();
    final s = e.toString().replaceFirst('Exception: ', '').trim();
    return s.isEmpty || s.length > 160 ? fallback : s;
  }

  static dynamic _unwrap(dynamic d) {
    if (d is Map && d['success'] == false) {
      throw Exception((d['message'] ?? 'Request failed').toString());
    }
    return d;
  }

  /// Response me se list nikalta hai: [..] ya {data:[..]} ya {items:[..]} etc.
  static List<Map<String, dynamic>> listOf(dynamic d) {
    if (d is List) {
      return [for (final e in d) if (e is Map) Map<String, dynamic>.from(e)];
    }
    if (d is Map) {
      for (final k in [
        'data', 'items', 'records', 'rows', 'list', 'results', 'bookings', 'plots', 'payouts', 'reports', 'ledger',
        'entries', 'transactions', 'advances', 'members', 'team', 'associates', 'directs', 'downline', 'customers',
        'requests', 'notifications', 'docs', 'direct', 'directTeam', 'downlines', 'downlineTeam',
        'teamMembers', 'children', 'referrals', 'payoutRequests', 'history',
      ]) {
        final v = d[k];
        if (v is List || v is Map) {
          final l = listOf(v);
          if (l.isNotEmpty || v is List) return l;
        }
      }
    }
    return const [];
  }

  /// Response me se ek object nikalta hai: {..} ya {data:{..}}
  static Map<String, dynamic> objectOf(dynamic d) {
    if (d is Map) {
      final inner = d['data'] ?? d['report'] ?? d['result'];
      if (inner is Map) return Map<String, dynamic>.from(inner);
      return Map<String, dynamic>.from(d);
    }
    return const {};
  }

  /// Number ko "₹ 1,23,456" format me badalta hai. Text pehle se ho to waisa hi rehne deta hai.
  static String rupees(dynamic v) {
    if (v == null) return '₹ 0';
    if (v is String && v.contains('₹')) return v;
    final n = v is num ? v : num.tryParse(v.toString().replaceAll(',', ''));
    if (n == null) return v.toString();
    final neg = n < 0;
    final s = n.abs().round().toString();
    String out;
    if (s.length <= 3) {
      out = s;
    } else {
      final last3 = s.substring(s.length - 3);
      var rest = s.substring(0, s.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      out = '${parts.join(',')},$last3';
    }
    return '${neg ? '-' : ''}₹ $out';
  }

  /// ISO date "2025-02-14T.." ko "14 Feb 2025" bana deta hai.
  static String niceDate(dynamic v) {
    final s = (v ?? '').toString();
    final d = DateTime.tryParse(s);
    if (d == null) return s;
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
  }

  /// Pehli non-empty key ki value.
  static String pick(Map<String, dynamic> j, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      Object? v = j;
      for (final part in k.split('.')) {
        v = v is Map ? v[part] : null;
      }
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return fallback;
  }
}
