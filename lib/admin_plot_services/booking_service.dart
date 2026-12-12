import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

import '../admin_plot_models/booking_model.dart';
import '../core/storage/session_storage.dart';

/// Admin → Plot module – NEW backend APIs (admin token)
///
///   Plots        : GET /plots/inventory · GET /plots/filters-meta · PATCH /plots/:id/status
///   Bookings     : GET /bookings · GET /bookings/:id · POST /bookings
///   Hold         : GET /plot-requests/lookup-plot · POST /plot-requests/admin-hold · GET /plot-requests
///                  PUT /plot-requests/:id/(approve|reject|release|convert-to-booking)
///   Payments     : GET /plot-payments/lookup · GET /plot-payments/emi-schedule · GET /plot-payments
///                  POST /plot-payments · PATCH /plot-payments/:id/cancel
///   Cancellation : GET /plot-cancellations/search-bookings · GET /plot-cancellations · POST /plot-cancellations
///   Registry     : GET /plot-registries/lookup · GET /plot-registries · POST /plot-registries · PUT /plot-registries/:id
class BookingService {
  /// Backend laptop IP – change only this line if the IP changes.
  static const String serverIp = '192.168.1.15';

  /// Older IPs this backend laptop has had – tried automatically if [serverIp] fails.
  static const List<String> _otherIps = ['192.168.1.21', '192.168.1.22'];

  static List<String> get _bases {
    final list = [
      'http://$serverIp:5000/api',
      for (final ip in _otherIps) 'http://$ip:5000/api',
      if (kIsWeb && Uri.base.host.isNotEmpty) 'http://${Uri.base.host}:5000/api',
      if (kIsWeb) 'http://localhost:5000/api',
      if (!kIsWeb) 'http://10.0.2.2:5000/api',
    ];
    return list.toSet().toList();
  }

  static String? _base;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 4),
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
    for (final base in [if (_base != null) _base!, ..._bases.where((b) => b != _base)]) {
      try {
        final res = await _dio.request('$base$path', data: data, queryParameters: query, options: opts);
        _base = base;
        debugPrint('[BOOKING] $method $path -> ${res.statusCode}');
        final d = res.data;
        if (d is Map && d['success'] == false) {
          throw Exception((d['message'] ?? 'Request failed').toString());
        }
        return d;
      } on DioException catch (e) {
        if (e.response == null) {
          // Request reached the server but the answer was slow: do NOT send it again
          // to another address (a payment could be saved twice).
          if (method != 'GET' && (e.type == DioExceptionType.receiveTimeout || e.type == DioExceptionType.sendTimeout)) {
            throw Exception('Server took too long to reply. Please check the list before trying again.');
          }
          debugPrint('[BOOKING] $method $base$path -> not reachable (${e.type.name})');
          continue; // not reachable on this base -> next
        }
        final code = e.response?.statusCode ?? 0;
        final body = e.response?.data;
        // Non-JSON 403 = some OTHER program on this port (macOS AirPlay uses 5000) -> next base.
        if (code == 403 && body is! Map) {
          debugPrint('[BOOKING] $method $base$path -> 403 (not our backend) – skipping');
          continue;
        }
        // Non-JSON 404 ("Cannot GET /api/...") = Express answered but this route is not in the running server.js
        if (code == 404 && body is! Map) {
          _base = base;
          final txt = body.toString().replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
          debugPrint('[BOOKING] $method $base$path -> 404 route missing: $txt');
          throw Exception('API route not found on backend: $method /api$path – restart / update the backend (npm start)');
        }
        _base = base;
        debugPrint('[BOOKING] $method $base$path -> $code ${e.response?.data}');
        throw Exception(_message(e));
      }
    }
    throw Exception('Backend not found (tried ${_bases.map((b) => Uri.parse(b).host).join(', ')}). Check npm start / IP.');
  }

  static String _message(DioException e) {
    final code = e.response?.statusCode;
    String msg = '';
    final d = e.response?.data;
    if (d is Map) msg = (d['message'] ?? d['error'] ?? '').toString();
    switch (code) {
      case 401:
        return 'Session expired. Please login again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return msg.isNotEmpty ? 'Record not found: $msg' : 'Record not found.';
      case 409:
        return msg.isNotEmpty ? msg : 'Conflict – this plot may already be booked.';
      default:
        return msg.isNotEmpty ? msg : 'Request failed ($code).';
    }
  }

  static List _list(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      for (final k in [
        'data',
        'bookings',
        'items',
        'results',
        'records',
        'schedule',
        'emiSchedule',
        'installments',
        'plots',
        'payments',
        'requests',
        'cancellations',
        'registries',
        'list'
      ]) {
        final v = res[k];
        if (v is List) return v;
        if (v is Map) {
          final inner = _list(v);
          if (inner.isNotEmpty) return inner;
        }
      }
    }
    return const [];
  }

  static Map<String, dynamic> _map(dynamic res) {
    if (res is Map) {
      final d = res['data'];
      if (d is Map) return Map<String, dynamic>.from(d);
      if (res['booking'] is Map) return Map<String, dynamic>.from(res['booking']);
      return Map<String, dynamic>.from(res);
    }
    return {};
  }

  static String _msgOf(dynamic res, String fallback) =>
      res is Map && (res['message'] ?? '').toString().trim().isNotEmpty ? res['message'].toString() : fallback;

  /// "01/12/2026" -> "2026-12-01"
  static String apiDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Site / sector / block / plot number as query (the website's "Find Plot" form)
  static Map<String, dynamic> plotQuery(PlotQuery q) => {
    'site': q.site,
    'sector': q.sector,
    'block': q.block,
    'plotNumber': q.plotNumber,
  };

  static Map<String, dynamic> _sub(Map m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is Map) return Map<String, dynamic>.from(v);
    }
    return {};
  }

  static String? _receipt(dynamic res) {
    if (res is! Map) return null;
    final v = res['receiptNo'] ?? _sub(res, ['data', 'payment', 'receipt'])['receiptNo'];
    return v?.toString();
  }

  // ═══════════════════════════ 1. PLOTS ═══════════════════════════
  /// Plot Master list – GET /plots/inventory?status=all
  static Future<List<BookingPlot>> fetchPlots() => fetchAllPlots();

  /// GET /plots/inventory  (site, sector, block, plotNumber, plc, status)
  static Future<List<BookingPlot>> fetchAllPlots(
      {String? status, String? siteName, String? sector, String? block, String? plotNumber, String? plc}) async {
    final res = await _request('GET', '/plots/inventory', query: {
      'status': (status == null || status.isEmpty) ? 'all' : status,
      if (siteName != null && siteName.isNotEmpty) 'site': siteName,
      if (sector != null && sector.isNotEmpty) 'sector': sector,
      if (block != null && block.isNotEmpty) 'block': block,
      if (plotNumber != null && plotNumber.isNotEmpty) 'plotNumber': plotNumber,
      if (plc != null && plc.isNotEmpty) 'plc': plc,
    });
    return _list(res).whereType<Map>().map(BookingPlot.fromApi).toList();
  }

  /// PATCH /plots/:id/status
  static Future<String> updatePlotStatus(String id, String status,
      {String customerName = '', String associateCode = '', String bookingNo = '', String remarks = ''}) async {
    final res = await _request('PATCH', '/plots/${Uri.encodeComponent(id)}/status', data: {
      'status': status,
      'customerName': customerName,
      'associateCode': associateCode,
      'bookingNo': bookingNo,
      'remarks': remarks,
    });
    return _msgOf(res, 'Plot status updated');
  }

  // ═══════════════════════════ 2. BOOKINGS ═══════════════════════════
  /// GET /bookings
  static Future<List<BookingApiRecord>> getBookings({Map<String, dynamic>? filters}) async {
    final res = await _request('GET', '/bookings', query: filters);
    return _list(res).whereType<Map>().map(BookingApiRecord.fromApi).toList();
  }

  /// GET /bookings/:id
  static Future<BookingApiRecord> getBookingDetails(String bookingId) async {
    final res = await _request('GET', '/bookings/${Uri.encodeComponent(bookingId)}');
    return BookingApiRecord.fromApi(_map(res));
  }

  /// POST /bookings  -> (message, created booking or null)
  static Future<(String, BookingApiRecord?)> createBooking(Map<String, dynamic> bookingData) async {
    final res = await _request('POST', '/bookings', data: bookingData);
    final m = _map(res);
    return (_msgOf(res, 'Plot booked successfully'), m.isEmpty ? null : BookingApiRecord.fromApi(m));
  }

  // ═══════════════════════════ 3. PAYMENTS ═══════════════════════════
  /// GET /plot-payments/lookup  -> the plot's booking with balance (null if not booked)
  static Future<BookingApiRecord?> paymentLookup(PlotQuery q) async {
    final res = await _request('GET', '/plot-payments/lookup', query: plotQuery(q));
    return _lookupBooking(res, q);
  }

  /// Merge {plot, booking, balance...} into one booking record
  static BookingApiRecord? _lookupBooking(dynamic res, PlotQuery q) {
    if (res is! Map) return null;
    final root = res['data'] is Map ? Map<String, dynamic>.from(res['data']) : Map<String, dynamic>.from(res);
    final booking = _sub(root, ['booking', 'activeBooking', 'bookingDetails']);
    final plot = _sub(root, ['plot', 'plotDetails']);
    final merged = <String, dynamic>{
      'siteName': q.site,
      'sectorName': q.sector,
      'blockName': q.block,
      'plotNumber': q.plotNumber,
      ...plot,
      ...root..removeWhere((k, v) => v is Map || v is List),
      ...booking,
    };
    if (plot['_id'] != null || plot['id'] != null) merged['plotId'] = merged['plotId'] ?? plot['_id'] ?? plot['id'];
    for (final k in ['payments', 'emiSchedule', 'emiHistory']) {
      if (root[k] is List && merged[k] == null) merged[k] = root[k];
    }
    if (booking.isEmpty && bkStr(merged, ['bookingNo', 'bookingNumber', 'customerName']).isEmpty) return null;
    return BookingApiRecord.fromApi(merged);
  }

  /// GET /plot-payments/emi-schedule
  static Future<List<EmiInstallment>> emiSchedule(PlotQuery q) async {
    final res = await _request('GET', '/plot-payments/emi-schedule', query: plotQuery(q));
    final list = _list(res).whereType<Map>().toList();
    return [for (var i = 0; i < list.length; i++) EmiInstallment.fromApi(list[i], i)];
  }

  /// GET /plot-payments  (Print Receipt list)
  static Future<List<Map<String, dynamic>>> payments() async {
    final res = await _request('GET', '/plot-payments');
    return _list(res).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  /// GET /plot-payments/:id  (Mongo _id or receiptNo)
  static Future<Map<String, dynamic>> payment(String idOrReceipt) async {
    final res = await _request('GET', '/plot-payments/${Uri.encodeComponent(idOrReceipt)}');
    return _map(res);
  }

  /// PATCH /plot-payments/:id/cancel
  static Future<String> cancelPayment(String id) async {
    final res = await _request('PATCH', '/plot-payments/${Uri.encodeComponent(id)}/cancel');
    return _msgOf(res, 'Payment cancelled');
  }

  /// POST /plot-payments – Pay Plot Amount / Pay EMI -> (message, receiptNo)
  static Future<(String, String)> createPayment(
      BookingApiRecord b, {
        required double amount,
        required String paymentDate,
        required String paymentMode,
        String paymentType = 'Plot Amount',
        int? installmentNo,
        int? totalEmis,
        String bankId = '',
        String bankName = '',
        String transactionRef = '',
        String remarks = '',
        bool sendSms = false,
      }) async {
    final isEmi = installmentNo != null;
    final res = await _request('POST', '/plot-payments', data: {
      'site': b.siteName,
      'sector': b.sectorName,
      'block': b.blockName,
      'plotNumber': b.plotNumber,
      'plotId': b.plotId,
      'bookingId': b.id,
      'customerId': b.customerMongoId,
      'customerCode': b.customerId,
      'customerName': b.customerName,
      'associateId': b.associateMongoId,
      'associateCode': b.associateId,
      'associateName': b.associateName,
      'amount': amount,
      'paymentType': isEmi ? 'EMI Installment' : paymentType,
      if (isEmi) 'installmentNo': installmentNo,
      'isEmi': isEmi,
      if (isEmi) 'totalEmis': totalEmis ?? b.emiMonths,
      'paymentMode': paymentMode,
      'bankId': bankId.isNotEmpty ? bankId : b.bankId,
      'bankName': bankName.isNotEmpty ? bankName : b.debitToBank,
      'transactionRef': transactionRef,
      'transactionDate': paymentDate,
      'paymentDate': paymentDate,
      'remarks': remarks,
      'sendSms': sendSms,
    });
    return (_msgOf(res, 'Payment received successfully.'), _receipt(res) ?? '');
  }

  /// Pay Plot Amount (kept for the existing screen)
  static Future<(String, String)> payAmount({
    required String bookingId,
    required double amount,
    required String paymentDate,
    required String paymentMode,
    String transactionReference = '',
    String remarks = '',
    BookingApiRecord? booking,
    String debitToBank = '',
  }) {
    final b = booking ?? BookingApiRecord.fromApi({'id': bookingId});
    return createPayment(b,
        amount: amount,
        paymentDate: paymentDate,
        paymentMode: paymentMode,
        bankName: debitToBank,
        transactionRef: transactionReference,
        remarks: remarks);
  }

  /// Pay EMI (kept for the existing screen)
  static Future<(String, String)> payEmi(
      BookingApiRecord b, {
        required int installmentNo,
        required double amount,
        required String paymentDate,
        required String paymentMode,
        String debitToBank = '',
        String transactionNo = '',
        String remarks = '',
      }) =>
      createPayment(b,
          amount: amount,
          paymentDate: paymentDate,
          paymentMode: paymentMode,
          installmentNo: installmentNo,
          totalEmis: b.emiMonths,
          bankName: debitToBank,
          transactionRef: transactionNo,
          remarks: remarks);

  // ═══════════════════════════ 4. CANCELLATION ═══════════════════════════
  /// GET /plot-cancellations/search-bookings?q=
  static Future<List<BookingApiRecord>> searchActiveBookings(String q) async {
    final res = await _request('GET', '/plot-cancellations/search-bookings', query: {'q': q});
    return _list(res).whereType<Map>().map(BookingApiRecord.fromApi).toList();
  }

  /// POST /plot-cancellations
  static Future<String> cancelPlot(
      BookingApiRecord b, {
        required double deduction,
        required double refundAmount,
        required String refundMode,
        String refundRefNo = '',
        String refundBankId = '',
        String refundBankName = '',
        String refundChequeNo = '',
        String? refundChequeDate,
        String remark = '',
        required String reason,
        required String cancelDate,
      }) async {
    final res = await _request('POST', '/plot-cancellations', data: {
      'bookingId': b.id,
      'cancelDate': cancelDate,
      'deductionAmount': deduction,
      'refundAmount': refundAmount,
      'refundMode': refundMode,
      'refundBankId': refundBankId,
      'refundBankName': refundBankName,
      'refundTransactionRef': refundRefNo,
      'refundChequeNo': refundChequeNo,
      'refundChequeDate': refundChequeDate,
      'remark': remark.isEmpty ? reason : remark,
      'cancellationReason': reason,
    });
    return _msgOf(res, 'Plot booking cancelled successfully.');
  }

  /// GET /plot-cancellations
  static Future<List<CancellationRecord>> cancelledList() async {
    final res = await _request('GET', '/plot-cancellations');
    return _list(res).whereType<Map>().map((e) => CancellationRecord(Map<String, dynamic>.from(e))).toList();
  }

  // ═══════════════════════════ 5. HOLD ═══════════════════════════
  /// GET /plot-requests/lookup-plot  -> plot (null if not found)
  static Future<BookingPlot?> holdLookup(PlotQuery q) async {
    final res = await _request('GET', '/plot-requests/lookup-plot', query: plotQuery(q));
    if (res is! Map) return null;
    final root = res['data'] is Map ? Map<String, dynamic>.from(res['data']) : Map<String, dynamic>.from(res);
    final plot = _sub(root, ['plot']).isNotEmpty ? _sub(root, ['plot']) : root;
    if (bkStr(plot, ['plotNumber', '_id', 'id']).isEmpty) return null;
    return BookingPlot.fromApi({'siteName': q.site, 'sectorName': q.sector, 'blockName': q.block, ...plot});
  }

  /// POST /plot-requests/admin-hold
  static Future<String> holdPlot(Map<String, dynamic> data) async {
    final res = await _request('POST', '/plot-requests/admin-hold', data: data);
    return _msgOf(res, 'Plot placed on hold successfully.');
  }

  /// GET /plot-requests  (hold + approval requests)
  static Future<List<PlotHoldRecord>> holds() async {
    final res = await _request('GET', '/plot-requests');
    return _list(res).whereType<Map>().map((e) => PlotHoldRecord(Map<String, dynamic>.from(e))).toList();
  }

  /// PUT /plot-requests/:id/(approve|reject|release|convert-to-booking)
  static Future<String> holdAction(String id, String action) async {
    final res = await _request('PUT', '/plot-requests/${Uri.encodeComponent(id)}/$action');
    return _msgOf(res, 'Request updated');
  }

  // ═══════════════════════════ 6. REGISTRY ═══════════════════════════
  /// GET /plot-registries/lookup  -> booking/plot for the registry form
  static Future<BookingApiRecord?> registryLookup(PlotQuery q) async {
    final res = await _request('GET', '/plot-registries/lookup', query: plotQuery(q));
    return _lookupBooking(res, q);
  }

  /// POST /plot-registries
  static Future<String> createRegistry(Map<String, dynamic> data) async {
    final res = await _request('POST', '/plot-registries', data: data);
    return _msgOf(res, 'Plot registry saved successfully.');
  }

  /// PUT /plot-registries/:id
  static Future<String> updateRegistry(String id, {String status = 'Registered', String remarks = ''}) async {
    final res = await _request('PUT', '/plot-registries/${Uri.encodeComponent(id)}', data: {'status': status, 'remarks': remarks});
    return _msgOf(res, 'Registry updated');
  }

  /// GET /plot-registries
  static Future<List<PlotRegistryRecord>> registries() async {
    final res = await _request('GET', '/plot-registries');
    return _list(res).whereType<Map>().map((e) => PlotRegistryRecord(Map<String, dynamic>.from(e))).toList();
  }
}
