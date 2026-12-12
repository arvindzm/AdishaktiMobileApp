library;

import '../admin_plot_models/booking_model.dart' show bkStr, bkNum, bkDate;

/// One record from any Accounts API (kept as the raw JSON map, read with flexible keys).
class AcRow {
  final Map<String, dynamic> raw;
  const AcRow(this.raw);

  String s(List<String> keys) => bkStr(raw, keys);
  double n(List<String> keys) => bkNum(raw, keys);
  String d(List<String> keys) => bkDate(bkStr(raw, keys));

  String get id => s(['_id', 'id']);
  String get status => s(['status', 'paymentStatus', 'verificationStatus']);
  String get remarks => s(['remarks', 'statusNotes', 'description', 'narration']);
}

/// Opening / closing summary of Day Book and Balance Sheet.
class AcSummary {
  final double opening;
  final double credit;
  final double debit;
  final double net;
  final double closing;
  const AcSummary({this.opening = 0, this.credit = 0, this.debit = 0, this.net = 0, this.closing = 0});

  factory AcSummary.fromApi(dynamic j) {
    if (j is! Map) return const AcSummary();
    return AcSummary(
      opening: bkNum(j, ['openingBalance', 'opening']),
      credit: bkNum(j, ['totalCredit', 'credit']),
      debit: bkNum(j, ['totalDebit', 'debit']),
      net: bkNum(j, ['netBalance', 'net', 'netOperationalSurplus']),
      closing: bkNum(j, ['closingBalance', 'closing']),
    );
  }
}

/// GET /accounts/day-book
class DayBookResult {
  final List<AcRow> rows;
  final AcSummary summary;
  final List<String> headTypes;
  final List<String> subHeads;
  const DayBookResult(this.rows, this.summary, this.headTypes, this.subHeads);
}

/// A label + amount line (balance sheet groups, charts).
class AcLine {
  final String label;
  final double amount;
  final double amount2;
  const AcLine(this.label, this.amount, [this.amount2 = 0]);
}

/// GET /accounts/balance-sheet
class BalanceSheetResult {
  final List<AcLine> assets;
  final List<AcLine> liabilities;
  final List<AcLine> equity;
  final Map<String, dynamic> summary;
  final List<AcLine> monthlyTrend; // amount = credit, amount2 = debit
  final List<AcLine> byCategory;
  final List<AcLine> byPaymentMode;
  final List<String> headTypes;
  final List<String> subHeads;
  final List<String> paymentModes;
  final List<AcRow> transactions;
  const BalanceSheetResult({
    this.assets = const [],
    this.liabilities = const [],
    this.equity = const [],
    this.summary = const {},
    this.monthlyTrend = const [],
    this.byCategory = const [],
    this.byPaymentMode = const [],
    this.headTypes = const [],
    this.subHeads = const [],
    this.paymentModes = const [],
    this.transactions = const [],
  });

  double get totalAssets => bkNum(summary, ['totalAssets']) != 0 ? bkNum(summary, ['totalAssets']) : assets.fold(0, (a, l) => a + l.amount);
  double get totalLiabEquity => bkNum(summary, ['totalLiabilitiesAndEquity', 'totalLiabilitiesEquity', 'totalLiabilities_equity']) != 0
      ? bkNum(summary, ['totalLiabilitiesAndEquity', 'totalLiabilitiesEquity', 'totalLiabilities_equity'])
      : [...liabilities, ...equity].fold(0, (a, l) => a + l.amount);
}
