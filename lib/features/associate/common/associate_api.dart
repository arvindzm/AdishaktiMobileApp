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
  // Business & Bookings
  // '' = route not on backend yet (checked 17 Dec: 404). Service then uses the admin route directly.
  static const bookings = ''; // was '/associates/my-bookings' // not on backend (404, checked 17 Dec)
  static const plotInventory = '/plots/inventory'; // GET  (already used by admin)
  static const businessReport = ''; // was '/associates/business-report' // not on backend (404, checked 17 Dec)

  // Accounts & Payout
  static const payoutLedger = ''; // was '/associates/payout-ledger' // not on backend (404, checked 17 Dec)
  static const payoutReports = ''; // was '/associates/payout-reports' // not on backend (404, checked 17 Dec)
  static const advancePayments = ''; // was '/associates/advance-payments' // not on backend (404, checked 17 Dec)
  static const payoutRequest = ''; // was '/associates/payout-request' // not on backend (404, checked 17 Dec)

  // Team (direct + downline abhi /associates aur /level-associates se ban jaate hain)
  static const binaryTree = ''; // was '/associates/binary-tree' // not on backend (404, checked 17 Dec)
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
    debugPrint('[ASSOCIATE API] GET $path -> ${res.statusCode}');
    return _unwrap(res.data);
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    if (path.isEmpty) throw const ApiNotAvailable();
    final res = await _dio.post('$baseUrl$path', data: body, options: await _options());
    debugPrint('[ASSOCIATE API] POST $path -> ${res.statusCode}');
    return _unwrap(res.data);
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
      for (final k in ['data', 'items', 'records', 'rows', 'list', 'results', 'bookings', 'plots']) {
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
