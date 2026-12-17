import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/payout_model.dart';

class PayoutService {
  /// Payout withdrawal request – POST AssociateEndpoints.payoutRequest
  static Future<Map<String, dynamic>> submitPayoutRequest({
    required double amount,
    required String paymentMode,
    required String bankAccountNo,
    required String ifscCode,
  }) async {
    try {
      final res = await AssociateApi.post(AssociateEndpoints.payoutRequest, {
        'amount': amount,
        'paymentMode': paymentMode,
        'bankAccountNo': bankAccountNo,
        'ifscCode': ifscCode,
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
        'message': 'Request could not be submitted. Unable to connect to the server, please try again later.',
      };
    }
  }

  /// Ledger history – GET AssociateEndpoints.payoutLedger (API na ho to demo)
  static Future<List<PayoutLedgerItem>> fetchLedgerHistory() async {
    try {
      final rows = AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.payoutLedger));
      final p = AssociateApi.pick;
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
      debugPrint('[ASSOCIATE] payout ledger API not ready: $e');
      return PayoutLedgerItem.sampleLedger;
    }
  }

  /// Monthly payout reports – GET AssociateEndpoints.payoutReports (API na ho to demo)
  static Future<List<PayoutReportItem>> fetchPayoutReports({
    String? payoutNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      final me = (await SessionStorage.getUserId()) ?? '';
      final rows = AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.payoutReports,
          query: {'payoutNo': payoutNo, 'fromDate': fromDate, 'toDate': toDate}));
      final p = AssociateApi.pick;
      String r(Map<String, dynamic> j, List<String> k) => AssociateApi.rupees(p(j, k, '0'));
      return [
        for (var i = 0; i < rows.length; i++)
          PayoutReportItem(
            srNo: i + 1,
            loginId: p(rows[i], ['loginId', 'associateCode', 'associateId'], me),
            firstName: p(rows[i], ['firstName', 'associateName', 'name']),
            payoutNo: p(rows[i], ['payoutNo', 'payoutNumber', 'id']),
            closingDate: AssociateApi.niceDate(p(rows[i], ['closingDate', 'date', 'createdAt'])),
            directIncome: r(rows[i], ['directIncome']),
            levelIncome: r(rows[i], ['levelIncome']),
            teamIncome: r(rows[i], ['teamIncome']),
            otherIncome: r(rows[i], ['otherIncome']),
            grossAmount: r(rows[i], ['grossAmount', 'gross']),
            adminCharges: r(rows[i], ['adminCharges', 'adminCharge']),
            tdsAmount: r(rows[i], ['tdsAmount', 'tds']),
            netPayable: r(rows[i], ['netPayable', 'netAmount', 'net']),
          ),
      ];
    } catch (e) {
      debugPrint('[ASSOCIATE] payout reports API not ready: $e');
      return PayoutReportItem.sampleReports;
    }
  }

  /// Advance payments – GET AssociateEndpoints.advancePayments (API na ho to demo)
  static Future<List<AdvancePaymentItem>> fetchAdvancePayments({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      final me = (await SessionStorage.getUserId()) ?? '';
      final rows = AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.advancePayments,
          query: {'fromDate': fromDate, 'toDate': toDate}));
      final p = AssociateApi.pick;
      return [
        for (var i = 0; i < rows.length; i++)
          AdvancePaymentItem(
            srNo: i + 1,
            paymentDate: AssociateApi.niceDate(p(rows[i], ['paymentDate', 'date', 'createdAt'])),
            associateId: p(rows[i], ['associateId', 'associateCode', 'loginId'], me),
            associateName: p(rows[i], ['associateName', 'name']),
            paymentMode: p(rows[i], ['paymentMode', 'mode'], '-'),
            bankDetails: p(rows[i], ['bankDetails', 'bankName', 'bank'], '-'),
            description: p(rows[i], ['description', 'remarks', 'narration']),
            amount: AssociateApi.rupees(p(rows[i], ['amount'], '0')),
          ),
      ];
    } catch (e) {
      debugPrint('[ASSOCIATE] advance payments API not ready: $e');
      return AdvancePaymentItem.sampleAdvanceList;
    }
  }
}
