import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

import '../admin_accounts_services/accounts_service.dart';
import '../admin_masters_services/masters_service.dart';
import '../admin_plot_services/booking_service.dart';
import '../admin_reports_models/reports_model.dart';
import '../core/storage/session_storage.dart';

/// Result of running a report
/// KPI sent by the backend: { label, value, format: number | currency | text }
class ServerKpi {
  final String label;
  final dynamic value;
  final String format;
  const ServerKpi(this.label, this.value, this.format);

  String get text {
    final n = value is num ? (value as num).toDouble() : double.tryParse('$value');
    if (format == 'currency' && n != null) return rShort(n);
    if (format == 'number' && n != null) return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    if (format == 'percent' && n != null) return '${n.toStringAsFixed(n == n.roundToDouble() ? 0 : 1)}%';
    return '${value ?? ''}';
  }
}

class ReportResult {
  final List<ReportRow> rows;
  final String endpoint; // which backend route answered ('' when demo)
  final bool demo; // backend route not ready -> demo rows
  final List<ServerKpi> kpis; // from the backend (shown instead of local KPIs)
  final List<Map<String, dynamic>> breakdown; // e.g. associateBreakdown
  const ReportResult(this.rows, this.endpoint, this.demo, {this.kpis = const [], this.breakdown = const []});
}

class ReportNoAccess implements Exception {
  final String message;
  ReportNoAccess(this.message);
  @override
  String toString() => message;
}

class _RouteMissing implements Exception {}

/// Admin → Reports (backend). Each report tries its sources in order
/// (see ReportRegistry). Query params = filter values (empty ones dropped).
class ReportsService {
  static List<String> get _bases =>
      kIsWeb ? ['http://${BookingService.serverIp}:5000/api'] : ['http://${BookingService.serverIp}:5000/api', 'http://10.0.2.2:5000/api'];
  static String? _base;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 40),
  ));

  static Future<dynamic> _get(String path, Map<String, dynamic> query) async {
    final token = (await SessionStorage.getToken()) ?? '';
    final opts = Options(headers: {
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
    final q = Map<String, dynamic>.from(query)..removeWhere((k, v) => v == null || '$v'.trim().isEmpty);
    for (final base in [if (_base != null) _base!, ..._bases.where((b) => b != _base)]) {
      try {
        final res = await _dio.get('$base$path', queryParameters: q, options: opts);
        _base = base;
        debugPrint('[REPORTS] GET $path $q -> ${res.statusCode}');
        final d = res.data;
        if (d is Map && d['success'] == false) throw Exception((d['message'] ?? 'Request failed').toString());
        if (d is String) throw _RouteMissing(); // HTML page, not an API
        return d;
      } on DioException catch (e) {
        if (e.response == null) continue;
        _base = base;
        final code = e.response?.statusCode ?? 0;
        final body = e.response?.data;
        debugPrint('[REPORTS] GET $path -> $code');
        if (code == 404) throw _RouteMissing();
        final m = body is Map ? (body['message'] ?? body['error'] ?? '').toString() : '';
        if (code == 401) throw Exception('Session expired. Please login again.');
        if (code == 403) throw ReportNoAccess(m.isNotEmpty ? m : 'You do not have permission to view this report.');
        throw Exception(m.isNotEmpty ? m : 'Request failed ($code).');
      }
    }
    throw Exception('Server not reachable (${BookingService.serverIp}:5000). Check backend is running.');
  }

  static List _list(dynamic res, List<String> keys) {
    if (res is List) return res;
    if (res is Map) {
      for (final k in [
        ...keys,
        'data',
        'rows',
        'items',
        'results',
        'records',
        'list',
        'report',
        'payouts',
        'payments',
        'bookings',
        'plots',
        'transactions'
      ]) {
        final v = res[k];
        if (v is List) return v;
        if (v is Map) {
          final inner = _list(v, keys);
          if (inner.isNotEmpty) return inner;
        }
      }
    }
    return const [];
  }

  /// Query params sent to backend
  static Map<String, dynamic> _query(ReportDefinition def, Map<String, String> f) {
    final q = <String, dynamic>{};
    for (final x in def.filters) {
      final v = (f[x.key] ?? '').trim();
      if (v.isEmpty) continue;
      q[x.apiKey ?? x.key] = v;
    }
    return q;
  }

  /// Local filtering so results are right even if backend ignores a param
  static List<ReportRow> applyLocal(ReportDefinition def, List<ReportRow> rows, Map<String, String> f) {
    DateTime? d(String? s) => s == null || s.isEmpty ? null : DateTime.tryParse(s);
    return rows.where((r) {
      for (final x in def.filters) {
        final v = (f[x.key] ?? '').trim().toLowerCase();
        if (v.isEmpty) continue;
        if (x.role == 'from' || x.role == 'to') {
          final rd = r.date(def.dateKeys);
          final fd = d(f[x.key]);
          if (rd == null || fd == null) continue;
          final day = DateTime(rd.year, rd.month, rd.day);
          if (x.role == 'from' && day.isBefore(fd)) return false;
          if (x.role == 'to' && day.isAfter(fd)) return false;
          continue;
        }
        if (x.match.isEmpty) continue;
        final rv = x.match.map((k) => r.s([k]).toLowerCase()).where((s) => s.isNotEmpty).toList();
        if (rv.isEmpty) continue; // field not in this API -> can't filter locally
        if (x.exact ? !rv.contains(v) : !rv.any((s) => s.contains(v))) return false;
      }
      return true;
    }).toList();
  }

  static Future<ReportResult> run(ReportDefinition def, Map<String, String> filters) async {
    final q = _query(def, filters);
    for (final src in def.sources) {
      try {
        final res = await _get(src.endpoint, {...src.fixedQuery, ...q});
        var list = _list(res, [...src.listKeys, 'rows']).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        if (src.transform != null) list = src.transform!(list, filters);
        final rows = applyLocal(def, list.map(ReportRow.new).toList(), filters);
        final kpis = <ServerKpi>[];
        final breakdown = <Map<String, dynamic>>[];
        if (res is Map) {
          final k = res['kpis'];
          if (k is List) {
            for (final e in k.whereType<Map>()) {
              kpis.add(ServerKpi('${e['label'] ?? ''}', e['value'], '${e['format'] ?? 'text'}'));
            }
          }
          final b = res['associateBreakdown'] ?? res['breakdown'];
          if (b is List) breakdown.addAll(b.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
        }
        return ReportResult(rows, src.endpoint, false, kpis: kpis, breakdown: breakdown);
      } on _RouteMissing {
        continue; // try next source
      }
    }
    // no backend route yet -> typed demo rows
    final rows = applyLocal(def, def.demo().map(ReportRow.new).toList(), filters);
    return ReportResult(rows, '', true);
  }

  // ── dropdown options ──
  static final Map<ROptions, List<String>> _cache = {};

  static Future<List<String>> options(ROptions o) async {
    if (_cache[o] != null) return _cache[o]!;
    List<String> out;
    switch (o) {
      case ROptions.sites:
        out = (await MastersService.fetchProjects()).map((p) => p.name).toList();
      case ROptions.sectors:
        out = (await MastersService.fetchAllSectors()).map((s) => s.name).toList();
      case ROptions.blocks:
        out = (await MastersService.fetchAllBlocks()).map((b) => b.name).toList();
      case ROptions.banks:
        out = (await AccountsService.banks()).map((b) => b.s(['bankName', 'name'])).toList();
      case ROptions.paymentModes:
        out = const ['Cash', 'Cheque', 'NEFT', 'RTGS', 'IMPS', 'UPI', 'DD', 'Bank Transfer', 'Card'];
      case ROptions.paymentTypes:
        out = const ['Booking Amount', 'Down Payment', 'EMI Installment', 'Full Payment', 'Other'];
      case ROptions.months:
        out = ReportRegistry.monthNames;
      case ROptions.years:
        out = [for (var y = DateTime.now().year + 1; y >= 2022; y--) '$y'];
      case ROptions.none:
        out = const [];
    }
    out = out.where((s) => s.trim().isNotEmpty).toSet().toList();
    if (o != ROptions.months && o != ROptions.years) _cache[o] = out;
    return out;
  }
}
