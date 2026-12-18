import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/payout_model.dart';

class PayoutService {
  /// Payout withdrawal request – POST /associates/me/payouts {amount, remarks}
  /// (bank details come from the associate's KYC on the server, so they are not sent).
  static Future<Map<String, dynamic>> submitPayoutRequest({
    required double amount,
    required String paymentMode,
    required String bankAccountNo,
    required String ifscCode,
  }) async {
    try {
      final res = await AssociateApi.post(AssociateEndpoints.payoutRequest, {
        'amount': amount,
        'remarks': 'Payout request via app – $paymentMode',
      });
      final msg = res is Map ? (res['message'] ?? '').toString() : '';
      return {
        'success': true,
        'message': msg.isNotEmpty ? msg : 'Payout request of ₹ ${amount.toStringAsFixed(2)} submitted successfully!',
      };
    } catch (e) {
      debugPrint('[ASSOCIATE] payout request failed: $e');
      // Paisa wali request ka jhootha "success" kabhi nahi dikhana
      return {
        'success': false,
        'message': AssociateApi.errorText(e, 'Request could not be submitted. Please try again later.'),
      };
    }
  }

  /// My earlier payout requests – GET /associates/me/payouts (raw rows, empty on error).
  static Future<List<Map<String, dynamic>>> payoutRequests() async {
    try {
      return AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.payoutRequest));
    } catch (e) {
      debugPrint('[ASSOCIATE] payout requests failed: $e');
      return const [];
    }
  }

  /// Logged-in associate ka code (uppercase).
  static Future<String> _me() async => ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();

  /// Row kis associate ki hai – code / loginId / nested associate object se.
  static bool _isMine(Map<String, dynamic> j, String me) {
    if (me.isEmpty) return false;
    final ids = [
      AssociateApi.pick(j, ['associateCode']),
      AssociateApi.pick(j, ['loginId']),
      AssociateApi.pick(j, ['associateId']),
      AssociateApi.pick(j, ['memberId']),
      AssociateApi.pick(j, ['associate.loginId']),
      AssociateApi.pick(j, ['associate.associateCode']),
      AssociateApi.pick(j, ['associate.associateId']),
    ];
    return ids.any((x) => x.trim().toUpperCase() == me);
  }

  static double _num(Map<String, dynamic> j, List<String> keys) =>
      double.tryParse(AssociateApi.pick(j, keys, '0').replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0;

  /// 1) Associate route  2) Admin route (sirf meri rows)  -> raw rows. Dono fail = khali list.
  static Future<List<Map<String, dynamic>>> _rows(
    String associatePath,
    String adminPath, {
    Map<String, dynamic> query = const {},
    Map<String, dynamic> adminQuery = const {},
  }) async {
    final me = await _me();
    try {
      return AssociateApi.listOf(await AssociateApi.get(associatePath, query: query));
    } catch (e) {
      debugPrint('[ASSOCIATE] $associatePath not available: $e');
    }
    try {
      final all = AssociateApi.listOf(await AssociateApi.get(adminPath, query: {...query, ...adminQuery}));
      return all.where((j) => _isMine(j, me)).toList();
    } catch (e) {
      debugPrint('[ASSOCIATE] $adminPath fallback failed: $e');
    }
    return const [];
  }

  /// Raw monthly payout rows (dashboard bhi yahi use karta hai)
  static Future<List<Map<String, dynamic>>> payoutRows({String? payoutNo, DateTime? fromDate, DateTime? toDate}) async {
    final me = await _me();
    return _rows(AssociateEndpoints.payoutReports, '/monthly-payouts/admin',
        query: {'payoutNo': payoutNo, 'fromDate': fromDate, 'toDate': toDate}, adminQuery: {'associateCode': me});
  }

  /// Raw advance rows
  static Future<List<Map<String, dynamic>>> advanceRows({DateTime? fromDate, DateTime? toDate}) async {
    final me = await _me();
    return _rows(AssociateEndpoints.advancePayments, '/associates/admin/advances',
        query: {'fromDate': fromDate, 'toDate': toDate}, adminQuery: {'associateCode': me});
  }

  /// Dashboard ke liye totals: levelIncome, tds, adminCharges, netPayable, gross, advance
  static Future<Map<String, double>> fetchTotals() async {
    final out = <String, double>{'levelIncome': 0, 'directIncome': 0, 'tds': 0, 'adminCharges': 0, 'netPayable': 0, 'gross': 0, 'advance': 0};
    // 1) One fast call: GET /associates/me/dashboard (if it carries the payout totals)
    try {
      final d = await AssociateApi.dashboardSummary();
      final pools = <Map<String, dynamic>>[d];
      for (final k in ['payout', 'payouts', 'payoutSummary', 'income', 'earnings', 'summary', 'stats', 'totals', 'wallet']) {
        if (d[k] is Map) pools.add(Map<String, dynamic>.from(d[k] as Map));
      }
      const keys = <String, List<String>>{
        'levelIncome': ['levelIncome', 'totalLevelIncome', 'levelCommission'],
        'directIncome': ['directIncome', 'totalDirectIncome', 'directCommission'],
        'tds': ['tdsAmount', 'tds', 'totalTds'],
        'adminCharges': ['adminCharges', 'adminCharge', 'totalAdminCharges'],
        'netPayable': ['netPayable', 'netAmount', 'totalNetPayable', 'netIncome'],
        'gross': ['grossAmount', 'gross', 'totalIncome', 'grossIncome'],
        'advance': ['advance', 'advanceAmount', 'totalAdvance', 'advancePaid'],
      };
      var found = 0;
      keys.forEach((name, ks) {
        for (final pool in pools) {
          final v = AssociateApi.pick(pool, ks);
          if (v.isNotEmpty) {
            out[name] = double.tryParse(v.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0;
            found++;
            break;
          }
        }
      });
      if (found >= 2) return out; // dashboard had the payout numbers – no need for the slower lists
    } catch (e) {
      debugPrint('[ASSOCIATE] dashboard summary not usable for payouts: $e');
    }
    out.updateAll((_, __) => 0);
    // 2) Payout report + advances lists
    final res = await Future.wait([
      payoutRows().catchError((_) => <Map<String, dynamic>>[]),
      advanceRows().catchError((_) => <Map<String, dynamic>>[]),
    ]);
    for (final j in res[0]) {
      out['levelIncome'] = out['levelIncome']! + _num(j, ['levelIncome', 'levelCommission', 'teamIncome']);
      out['directIncome'] = out['directIncome']! + _num(j, ['directIncome', 'directCommission', 'selfIncome']);
      out['tds'] = out['tds']! + _num(j, ['tdsAmount', 'tds']);
      out['adminCharges'] = out['adminCharges']! + _num(j, ['adminCharges', 'adminCharge']);
      out['netPayable'] = out['netPayable']! + _num(j, ['netPayable', 'netAmount', 'net']);
      out['gross'] = out['gross']! + _num(j, ['grossAmount', 'gross', 'totalIncome']);
    }
    for (final j in res[1]) {
      out['advance'] = out['advance']! + _num(j, ['amount', 'advanceAmount']);
    }
    return out;
  }

  /// Ledger history.
  /// 1) GET AssociateEndpoints.payoutLedger
  /// 2) Nahi mila to: monthly payouts (credit) + advances (debit) se khud ledger banta hai.
  static Future<List<PayoutLedgerItem>> fetchLedgerHistory() async {
    final p = AssociateApi.pick;
    try {
      final rows = AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.payoutLedger));
      return [
        for (var i = 0; i < rows.length; i++)
          PayoutLedgerItem(
            srNo: i + 1,
            date: AssociateApi.niceDate(p(rows[i], ['date', 'createdAt', 'transactionDate'])),
            particulars: p(rows[i], ['particulars', 'description', 'remarks', 'narration']),
            paymentMode: p(rows[i], ['paymentMode', 'mode'], '-'),
            referenceNo: p(rows[i], ['referenceNo', 'refNo', 'transactionId', 'utr'], '-'),
            credit: AssociateApi.rupees(p(rows[i], ['credit', 'creditAmount'], '0')),
            debit: AssociateApi.rupees(p(rows[i], ['debit', 'debitAmount'], '0')),
            netBalance: AssociateApi.rupees(p(rows[i], ['netBalance', 'balance', 'runningBalance'], '0')),
          ),
      ];
    } catch (e) {
      debugPrint('[ASSOCIATE] payout ledger route not available, building from payouts + advances: $e');
    }

    final res = await Future.wait([
      payoutRows().catchError((_) => <Map<String, dynamic>>[]),
      advanceRows().catchError((_) => <Map<String, dynamic>>[]),
    ]);
    final entries = <({DateTime at, String date, String text, String mode, String ref, double cr, double dr})>[];
    DateTime dt(Map<String, dynamic> j, List<String> k) => DateTime.tryParse(p(j, k)) ?? DateTime(2000);
    for (final j in res[0]) {
      final no = p(j, ['payoutNo', 'payoutNumber', 'closingNo']);
      final month = p(j, ['month']);
      final year = p(j, ['year']);
      entries.add((
        at: dt(j, ['closingDate', 'releasedAt', 'paidAt', 'createdAt', 'date']),
        date: AssociateApi.niceDate(p(j, ['closingDate', 'releasedAt', 'paidAt', 'createdAt', 'date'])),
        text: 'Payout${no.isNotEmpty ? ' $no' : ''}${month.isNotEmpty ? ' ($month/$year)' : ''} – ${p(j, ['status'], 'Generated')}',
        mode: p(j, ['paymentMode', 'mode'], '-'),
        ref: p(j, ['transactionRef', 'referenceNo', 'utr', 'payoutNo'], '-'),
        cr: _num(j, ['netPayable', 'netAmount', 'net']),
        dr: 0,
      ));
    }
    for (final j in res[1]) {
      entries.add((
        at: dt(j, ['paymentDate', 'date', 'createdAt']),
        date: AssociateApi.niceDate(p(j, ['paymentDate', 'date', 'createdAt'])),
        text: 'Advance payment${p(j, ['description', 'remarks']).isNotEmpty ? ' – ${p(j, ['description', 'remarks'])}' : ''}',
        mode: p(j, ['paymentMode', 'mode'], '-'),
        ref: p(j, ['referenceNo', 'transactionRef', 'chequeNo', 'utr'], '-'),
        cr: 0,
        dr: _num(j, ['amount', 'advanceAmount']),
      ));
    }
    entries.sort((a, b) => a.at.compareTo(b.at));
    var bal = 0.0;
    final out = <PayoutLedgerItem>[];
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      bal += e.cr - e.dr;
      out.add(PayoutLedgerItem(
        srNo: i + 1,
        date: e.date,
        particulars: e.text,
        paymentMode: e.mode,
        referenceNo: e.ref,
        credit: AssociateApi.rupees(e.cr),
        debit: AssociateApi.rupees(e.dr),
        netBalance: AssociateApi.rupees(bal),
      ));
    }
    return out;
  }

  /// Monthly payout reports – associate route, warna /monthly-payouts/admin me se sirf meri rows
  static Future<List<PayoutReportItem>> fetchPayoutReports({
    String? payoutNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final me = (await SessionStorage.getUserId()) ?? '';
    final rows = await payoutRows(payoutNo: payoutNo, fromDate: fromDate, toDate: toDate);
    final p = AssociateApi.pick;
    String r(Map<String, dynamic> j, List<String> k) => AssociateApi.rupees(p(j, k, '0'));
    return [
      for (var i = 0; i < rows.length; i++)
        PayoutReportItem(
          srNo: i + 1,
          loginId: p(rows[i], ['loginId', 'associateCode', 'associate.loginId', 'associateId'], me),
          firstName: p(rows[i], ['firstName', 'associateName', 'associate.fullName', 'name']),
          payoutNo: p(rows[i], ['payoutNo', 'payoutNumber', 'id', '_id']),
          closingDate: AssociateApi.niceDate(p(rows[i], ['closingDate', 'date', 'createdAt'])),
          directIncome: r(rows[i], ['directIncome', 'directCommission']),
          levelIncome: r(rows[i], ['levelIncome', 'levelCommission']),
          teamIncome: r(rows[i], ['teamIncome']),
          otherIncome: r(rows[i], ['otherIncome']),
          grossAmount: r(rows[i], ['grossAmount', 'gross', 'totalIncome']),
          adminCharges: r(rows[i], ['adminCharges', 'adminCharge']),
          tdsAmount: r(rows[i], ['tdsAmount', 'tds']),
          netPayable: r(rows[i], ['netPayable', 'netAmount', 'net']),
        ),
    ];
  }

  /// Advance payments – associate route, warna /associates/admin/advances me se sirf meri rows
  static Future<List<AdvancePaymentItem>> fetchAdvancePayments({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final me = (await SessionStorage.getUserId()) ?? '';
    final rows = await advanceRows(fromDate: fromDate, toDate: toDate);
    final p = AssociateApi.pick;
    return [
      for (var i = 0; i < rows.length; i++)
        AdvancePaymentItem(
          srNo: i + 1,
          paymentDate: AssociateApi.niceDate(p(rows[i], ['paymentDate', 'date', 'createdAt'])),
          associateId: p(rows[i], ['associateCode', 'loginId', 'associate.loginId', 'associateId'], me),
          associateName: p(rows[i], ['associateName', 'associate.fullName', 'name']),
          paymentMode: p(rows[i], ['paymentMode', 'mode'], '-'),
          bankDetails: p(rows[i], ['bankDetails', 'bankName', 'bank'], '-'),
          description: p(rows[i], ['description', 'remarks', 'narration']),
          amount: AssociateApi.rupees(p(rows[i], ['amount', 'advanceAmount'], '0')),
        ),
    ];
  }
}
