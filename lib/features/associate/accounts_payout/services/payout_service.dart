import '../models/payout_model.dart';

class PayoutService {
  /// Prepared for future API integration: submits a payout withdrawal request.
  static Future<Map<String, dynamic>> submitPayoutRequest({
    required double amount,
    required String paymentMode,
    required String bankAccountNo,
    required String ifscCode,
  }) async {
    // Local demonstration response ready for API wiring
    await Future.delayed(const Duration(milliseconds: 800));
    return {
      'success': true,
      'message': 'Payout request of ₹ ${amount.toStringAsFixed(2)} submitted successfully! Admin will process the transaction within 24 hours.',
    };
  }

  /// Prepared for future API integration: fetches Associate ledger history.
  static Future<List<PayoutLedgerItem>> fetchLedgerHistory() async {
    return PayoutLedgerItem.sampleLedger;
  }

  /// Prepared for future API integration: fetches Monthly payout reports.
  static Future<List<PayoutReportItem>> fetchPayoutReports({
    String? payoutNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    return PayoutReportItem.sampleReports;
  }

  /// Prepared for future API integration: fetches Advance payment list.
  static Future<List<AdvancePaymentItem>> fetchAdvancePayments({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    return AdvancePaymentItem.sampleAdvanceList;
  }
}
