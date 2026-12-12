import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

import '../admin_accounts_models/accounts_model.dart';
import '../admin_plot_models/booking_model.dart' show bkStr, bkNum;
import '../admin_plot_services/booking_service.dart';
import '../core/storage/session_storage.dart';

/// Admin → Accounts  (LIVE backend APIs, admin token)
///
///  1 Approve Payment   : GET /plot-payments · PATCH /plot-payments/:id/verify
///                        GET /associates/admin/payouts · PUT /associates/admin/payouts/:id
///  2 Pay Payout        : GET /monthly-payouts/admin/pending-balances · POST /monthly-payouts/admin/run-closing
///                        PUT /monthly-payouts/admin/:id/status · GET /banks
///  3 Payout List       : GET /monthly-payouts/admin?status=Approved,Paid&fromDate=&toDate=
///  4 Advance Payment   : GET /associates · GET /level-associates · POST /associates/admin/advances
///  5 Advance List      : GET /associates/admin/advances · DELETE /associates/admin/advances/:id
///  6 Day Book          : GET /accounts/day-book
///  7 Expense Entry     : GET /account-heads · POST/GET /accounts/expenses · PATCH /accounts/expenses/:id/cancel
///  8 Other Income      : POST/GET /accounts/other-incomes · PATCH /accounts/other-incomes/:id/cancel
///  9 Balance Sheet     : GET /accounts/balance-sheet?asOfDate=
class AccountsService {
  static List<String> get _bases => kIsWeb
      ? ['http://${BookingService.serverIp}:5000/api']
      : ['http://${BookingService.serverIp}:5000/api', 'http://10.0.2.2:5000/api'];
  static String? _base;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
  ));

  static Future<dynamic> _request(String method, String path, {Object? data, Map<String, dynamic>? query}) async {
    final token = (await SessionStorage.getToken()) ?? '';
    final opts = Options(method: method, headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
    final q = query == null ? null : (Map<String, dynamic>.from(query)..removeWhere((k, v) => v == null || '$v'.isEmpty));
    for (final base in [if (_base != null) _base!, ..._bases.where((b) => b != _base)]) {
      try {
        final res = await _dio.request('$base$path', data: data, queryParameters: q, options: opts);
        _base = base;
        debugPrint('[ACCOUNTS] $method $path -> ${res.statusCode}');
        final d = res.data;
        if (d is Map && d['success'] == false) throw Exception((d['message'] ?? 'Request failed').toString());
        return d;
      } on DioException catch (e) {
        if (e.response == null) {
          if (method != 'GET' && (e.type == DioExceptionType.receiveTimeout || e.type == DioExceptionType.sendTimeout)) {
            throw Exception('Server took too long to reply. Please check the list before trying again.');
          }
          continue;
        }
        _base = base;
        final code = e.response?.statusCode ?? 0;
        final body = e.response?.data;
        debugPrint('[ACCOUNTS] $method $base$path -> $code $body');
        if (code == 404 && body is! Map) throw Exception('API route not found on backend: $method /api$path');
        final m = body is Map ? (body['message'] ?? body['error'] ?? '').toString() : '';
        if (code == 401) throw Exception('Session expired. Please login again.');
        if (code == 403) throw Exception(m.isNotEmpty ? m : 'Only Admin can do this.');
        throw Exception(m.isNotEmpty ? m : 'Request failed ($code).');
      }
    }
    throw Exception('Server not reachable (${BookingService.serverIp}:5000). Check backend is running.');
  }

  static List _list(dynamic res, [List<String> keys = const []]) {
    if (res is List) return res;
    if (res is Map) {
      for (final k in [...keys, 'data', 'items', 'results', 'records', 'list', 'payouts', 'payments', 'advances', 'transactions', 'expenses', 'incomes', 'associates', 'banks', 'heads', 'accountHeads']) {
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

  static List<AcRow> _rows(dynamic res, [List<String> keys = const []]) =>
      _list(res, keys).whereType<Map>().map((m) => AcRow(Map<String, dynamic>.from(m))).toList();

  static Map<String, dynamic> _root(dynamic res) =>
      res is Map ? (res['data'] is Map ? Map<String, dynamic>.from(res['data']) : Map<String, dynamic>.from(res)) : {};

  static String _msg(dynamic res, String fallback) =>
      res is Map && '${res['message'] ?? ''}'.trim().isNotEmpty ? '${res['message']}' : fallback;

  static String apiDate(DateTime? d) =>
      d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static List<String> _strings(dynamic v) {
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (e is Map) bkStr(e, ['name', 'label', 'value', 'title']) else '$e'
    ].where((x) => x.trim().isNotEmpty).toList();
  }

  static List<AcLine> _lines(dynamic v, {String a2 = ''}) {
    if (v is Map) return [for (final e in v.entries) if (e.value is num) AcLine(_title('${e.key}'), (e.value as num).toDouble())];
    if (v is! List) return const [];
    return [
      for (final e in v.whereType<Map>())
        AcLine(
          bkStr(e, ['label', 'name', 'title', 'category', 'head', 'month', 'mode', 'paymentMode', '_id']),
          bkNum(e, ['amount', 'value', 'total', 'credit', 'inflow', 'balance']),
          a2.isEmpty ? 0 : bkNum(e, [a2, 'outflow']),
        )
    ];
  }

  static String _title(String k) => k
      .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  // ───────────────────────── common ─────────────────────────
  /// GET /banks
  static Future<List<AcRow>> banks() async => _rows(await _request('GET', '/banks'));

  /// GET /account-heads
  static Future<List<AcRow>> accountHeads() async => _rows(await _request('GET', '/account-heads'));

  // ───────────────────────── 1. Approve Payment ─────────────────────────
  static Future<List<AcRow>> plotPayments() async => _rows(await _request('GET', '/plot-payments'));

  /// PATCH /plot-payments/:id/verify  {status: Verified | Rejected, remarks}
  static Future<String> verifyPlotPayment(String id, {required String status, String remarks = ''}) async {
    final res = await _request('PATCH', '/plot-payments/${Uri.encodeComponent(id)}/verify', data: {'status': status, 'remarks': remarks});
    return _msg(res, 'Payment $status');
  }

  static Future<List<AcRow>> payoutRequests() async => _rows(await _request('GET', '/associates/admin/payouts'));

  /// PUT /associates/admin/payouts/:id  {status, paymentMode, transactionRef, remarks}
  static Future<String> updatePayoutRequest(String id,
      {required String status, String paymentMode = '', String transactionRef = '', String remarks = ''}) async {
    final res = await _request('PUT', '/associates/admin/payouts/${Uri.encodeComponent(id)}',
        data: {'status': status, 'paymentMode': paymentMode, 'transactionRef': transactionRef, 'remarks': remarks});
    return _msg(res, 'Request $status');
  }

  // ───────────────────────── 2. Pay Payout ─────────────────────────
  static Future<List<AcRow>> pendingBalances({int? month, int? year}) async =>
      _rows(await _request('GET', '/monthly-payouts/admin/pending-balances', query: {'month': month, 'year': year}), ['balances', 'pending']);

  static Future<String> runPayoutClosing(int month, int year) async {
    final res = await _request('POST', '/monthly-payouts/admin/run-closing', data: {'month': month, 'year': year});
    return _msg(res, 'Payout closing completed');
  }

  /// PUT /monthly-payouts/admin/:id/status
  static Future<String> releasePayout(String id, Map<String, dynamic> body) async {
    final res = await _request('PUT', '/monthly-payouts/admin/${Uri.encodeComponent(id)}/status', data: body);
    return _msg(res, 'Payout updated');
  }

  // ───────────────────────── 3. Associate Payout List ─────────────────────────
  static Future<List<AcRow>> approvedPayouts({DateTime? from, DateTime? to}) async => _rows(await _request('GET', '/monthly-payouts/admin',
      query: {'status': 'Approved,Paid', 'fromDate': apiDate(from), 'toDate': apiDate(to)}));

  // ───────────────────────── 4. Advance Payment ─────────────────────────
  static List<AcRow>? _members;

  /// GET /associates + GET /level-associates  -> find by login / associate code
  static Future<AcRow?> findMember(String code, {bool refresh = false}) async {
    if (_members == null || refresh) {
      final all = <AcRow>[];
      for (final p in ['/associates', '/level-associates']) {
        try {
          all.addAll(_rows(await _request('GET', p)));
        } catch (e) {
          debugPrint('[ACCOUNTS] $p: $e');
        }
      }
      _members = all;
    }
    final c = code.trim().toLowerCase();
    for (final m in _members!) {
      final ids = [m.s(['loginId']), m.s(['associateCode']), m.s(['associateId']), m.s(['memberId']), m.s(['code'])];
      if (ids.any((x) => x.toLowerCase() == c)) return m;
    }
    return null;
  }

  /// POST /associates/admin/advances
  static Future<String> createAdvance(Map<String, dynamic> body) async {
    final res = await _request('POST', '/associates/admin/advances', data: body);
    return _msg(res, 'Advance payment saved');
  }

  // ───────────────────────── 5. Advance Payment List ─────────────────────────
  static Future<List<AcRow>> advances({String code = '', DateTime? from, DateTime? to, String search = ''}) async =>
      _rows(await _request('GET', '/associates/admin/advances',
          query: {'associateCode': code, 'fromDate': apiDate(from), 'toDate': apiDate(to), 'search': search}));

  static Future<String> deleteAdvance(String id) async =>
      _msg(await _request('DELETE', '/associates/admin/advances/${Uri.encodeComponent(id)}'), 'Advance payment deleted');

  // ───────────────────────── 6. Day Book ─────────────────────────
  static Future<DayBookResult> dayBook({DateTime? from, DateTime? to, String headType = '', String subHead = ''}) async {
    final res = await _request('GET', '/accounts/day-book',
        query: {'fromDate': apiDate(from), 'toDate': apiDate(to), 'headType': headType, 'subHead': subHead});
    final root = _root(res);
    final meta = root['filtersMeta'] is Map ? root['filtersMeta'] as Map : const {};
    return DayBookResult(
      _rows(root, ['transactions']),
      AcSummary.fromApi(root['summary']),
      _strings(meta['headTypes']),
      _strings(meta['subHeads']),
    );
  }

  // ───────────────────────── 7. Expense Entry ─────────────────────────
  static Future<String> createExpense(Map<String, dynamic> body) async =>
      _msg(await _request('POST', '/accounts/expenses', data: body), 'Expense saved');

  static Future<List<AcRow>> expenses({DateTime? from, DateTime? to, String status = ''}) async =>
      _rows(await _request('GET', '/accounts/expenses', query: {'fromDate': apiDate(from), 'toDate': apiDate(to), 'status': status}));

  static Future<String> cancelExpense(String id) async =>
      _msg(await _request('PATCH', '/accounts/expenses/${Uri.encodeComponent(id)}/cancel'), 'Expense cancelled');

  // ───────────────────────── 8. Credit Other Income ─────────────────────────
  static Future<String> createOtherIncome(Map<String, dynamic> body) async =>
      _msg(await _request('POST', '/accounts/other-incomes', data: body), 'Income credited');
  static Future<List<AcRow>> otherIncomes({DateTime? from, DateTime? to, String status = ''}) async =>
      _rows(await _request('GET', '/accounts/other-incomes', query: {'fromDate': apiDate(from), 'toDate': apiDate(to), 'status': status}));

  static Future<String> cancelOtherIncome(String id) async =>
      _msg(await _request('PATCH', '/accounts/other-incomes/${Uri.encodeComponent(id)}/cancel'), 'Income cancelled');

  // ───────────────────────── 9. Balance Sheet ─────────────────────────
  static Future<BalanceSheetResult> balanceSheet(DateTime asOf) async {
    final root = _root(await _request('GET', '/accounts/balance-sheet', query: {'asOfDate': apiDate(asOf)}));
    final charts = root['charts'] is Map ? root['charts'] as Map : const {};
    final meta = root['filtersMeta'] is Map ? root['filtersMeta'] as Map : const {};
    return BalanceSheetResult(
      assets: _lines(root['assets']),
      liabilities: _lines(root['liabilities']),
      equity: _lines(root['equity']),
      summary: root['summary'] is Map ? Map<String, dynamic>.from(root['summary']) : const {},
      monthlyTrend: _lines(charts['monthlyTrend'], a2: 'debit'),
      byCategory: _lines(charts['byCategory']),
      byPaymentMode: _lines(charts['byPaymentMode']),
      headTypes: _strings(meta['headTypes']),
      subHeads: _strings(meta['subHeads']),
      paymentModes: _strings(meta['paymentModes']),
      transactions: _rows(root, ['transactions']),
    );
  }

  /// small helper for screens
  static double sum(Iterable<AcRow> rows, List<String> keys) => rows.fold(0, (a, r) => a + bkNum(r.raw, keys));
}
