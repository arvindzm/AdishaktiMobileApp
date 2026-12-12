import 'package:material_ui/material_ui.dart';

import '../admin_plot_models/booking_model.dart' show bkStr, bkNum;

/// ═══════════════════════════════════════════════════════════════════
///  ADMIN → REPORTS  ·  typed ReportDefinition registry
///  Every report = filters + KPIs + columns + saved views + API sources.
///  Sources are tried in order: the first one the backend has is used.
///  If no backend route exists yet, typed demo rows are shown (banner).
/// ═══════════════════════════════════════════════════════════════════

enum RFType { text, date, select, month, year }

enum RCType { text, money, date, percent, status, number }

/// Where a select filter gets its options from
enum ROptions { none, sites, sectors, blocks, banks, paymentModes, paymentTypes, months, years }

class RFilter {
  final String key; // stored value key + default query param
  final String label;
  final IconData icon;
  final RFType type;
  final ROptions source;
  final List<String> options;
  final String? apiKey; // query param name (null -> key)
  final List<String> match; // row keys for local filtering ("contains")
  final bool exact; // exact match instead of contains
  final String? role; // 'from' / 'to' for date range
  const RFilter(this.key, this.label, this.icon,
      {this.type = RFType.text,
        this.source = ROptions.none,
        this.options = const [],
        this.apiKey,
        this.match = const [],
        this.exact = false,
        this.role});
}

class RColumn {
  final String key;
  final String label;
  final List<String> keys; // source keys (dotted paths allowed)
  final RCType type;
  final bool pinned; // identity column (pinned left)
  final bool visible; // visible by default
  final bool total; // sum in totals row
  final String group; // header group (Plot Count report)
  const RColumn(this.key, this.label, this.keys,
      {this.type = RCType.text, this.pinned = false, this.visible = true, this.total = false, this.group = ''});

  double get width => switch (type) {
    RCType.money => 116,
    RCType.date => 100,
    RCType.status => 108,
    RCType.percent => 84,
    RCType.number => 84,
    RCType.text => pinned ? 150 : 140,
  };
}

class ReportRow {
  final Map<String, dynamic> raw;
  const ReportRow(this.raw);

  String s(List<String> keys) => bkStr(raw, keys);
  double n(List<String> keys) => bkNum(raw, keys);

  DateTime? date(List<String> keys) {
    final v = s(keys);
    if (v.isEmpty) return null;
    final iso = DateTime.tryParse(v);
    if (iso != null) return iso.toLocal();
    final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(v);
    return m == null ? null : DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  }

  /// value used for sort / filter
  dynamic sortValue(RColumn c) => switch (c.type) {
    RCType.money || RCType.number || RCType.percent => n(c.keys),
    RCType.date => date(c.keys)?.millisecondsSinceEpoch ?? 0,
    _ => s(c.keys).toLowerCase(),
  };
}

class RKpi {
  final String label;
  final IconData icon;
  final Color color;
  final String Function(List<ReportRow> rows, Map<String, String> filters) value;
  const RKpi(this.label, this.icon, this.color, this.value);
}

class RView {
  final String name;
  final Map<String, String> Function() values;
  const RView(this.name, this.values);
}

/// One backend source. [transform] reshapes raw rows (e.g. derive fields, filter).
class RSource {
  final String endpoint;
  final List<String> listKeys;
  final List<Map<String, dynamic>> Function(List<Map<String, dynamic>> rows, Map<String, String> filters)? transform;
  final Map<String, String> fixedQuery;
  const RSource(this.endpoint, {this.listKeys = const [], this.transform, this.fixedQuery = const {}});
}

class RAction {
  final String label;
  final IconData icon;
  final String id;
  const RAction(this.id, this.label, this.icon);
}

/// Second tab view (e.g. Associate Breakdown) — rows grouped by [groupKeys]
class RBreakdown {
  final String title;
  final List<String> groupKeys;
  final List<RColumn> columns; // keys refer to generated fields
  final List<Map<String, dynamic>> Function(List<ReportRow> rows) build;
  const RBreakdown(this.title, this.groupKeys, this.columns, this.build);
}

class ReportDefinition {
  final String id;
  final String category;
  final String route;
  final String title;
  final String description;
  final String permission;
  final IconData icon;
  final List<RFilter> filters;
  final List<RKpi> kpis;
  final List<RColumn> columns;
  final List<RView> views;
  final List<String> exports;
  final List<RSource> sources;
  final List<String> dateKeys; // used by from/to filters locally
  final List<RAction> actions;
  final RBreakdown? breakdown;
  final List<Map<String, dynamic>> Function() demo;
  final bool autoRun;
  const ReportDefinition({
    required this.id,
    required this.category,
    required this.route,
    required this.title,
    required this.description,
    required this.icon,
    required this.columns,
    required this.sources,
    required this.demo,
    this.permission = 'reports.view',
    this.filters = const [],
    this.kpis = const [],
    this.views = const [],
    this.exports = const ['Copy', 'CSV', 'Excel', 'Print'],
    this.dateKeys = const ['date', 'createdAt'],
    this.actions = const [],
    this.breakdown,
    this.autoRun = false,
  });

  RColumn get identity => columns.firstWhere((c) => c.pinned, orElse: () => columns.first);
}

// ───────────────────────── helpers ─────────────────────────
String rDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _today() => DateTime.now();
Map<String, String> _lastDays(int n) => {'fromDate': rDate(_today().subtract(Duration(days: n))), 'toDate': rDate(_today())};
Map<String, String> _thisMonth() => {'fromDate': rDate(DateTime(_today().year, _today().month, 1)), 'toDate': rDate(_today())};
Map<String, String> _lastMonth() {
  final t = _today();
  return {'fromDate': rDate(DateTime(t.year, t.month - 1, 1)), 'toDate': rDate(DateTime(t.year, t.month, 0))};
}

double _sum(List<ReportRow> r, List<String> k) => r.fold<double>(0, (a, x) => a + x.n(k));

String rMoney(double v) {
  final neg = v < 0;
  final s = v.abs().round().toString();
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
  return '${neg ? '-' : ''}₹$out';
}

String rShort(double v) {
  final a = v.abs();
  if (a >= 10000000) return '₹${(v / 10000000).toStringAsFixed(2)} Cr';
  if (a >= 100000) return '₹${(v / 100000).toStringAsFixed(2)} L';
  return rMoney(v);
}

const _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

// ── common filters ──
const _fFrom = RFilter('fromDate', 'From Date', Icons.event_rounded, type: RFType.date, role: 'from');
const _fTo = RFilter('toDate', 'To Date', Icons.event_available_rounded, type: RFType.date, role: 'to');
const _fPayoutNo = RFilter('payoutNo', 'Payout No', Icons.confirmation_number_outlined, match: ['payoutNo', 'payoutId', 'closingNo']);
const _fSite = RFilter('site', 'Select Site', Icons.location_city_rounded,
    type: RFType.select, source: ROptions.sites, match: ['siteName', 'site', 'projectName', 'plot.siteName']);
const _fSector = RFilter('sector', 'Select Sector', Icons.grid_view_rounded,
    type: RFType.select, source: ROptions.sectors, match: ['sectorName', 'sector', 'plot.sectorName']);
const _fBlock = RFilter('block', 'Select Block', Icons.view_module_rounded,
    type: RFType.select, source: ROptions.blocks, match: ['blockName', 'block', 'plot.blockName']);
const _fPlot = RFilter('plotNumber', 'Plot Number', Icons.tag_rounded, match: ['plotNumber', 'plotNo', 'plot.plotNumber'], exact: true);
const _fAssoc =
RFilter('associateCode', 'Associate ID', Icons.badge_outlined, match: ['associateCode', 'associateId', 'loginId', 'associate.associateCode']);
const _fCust = RFilter('customerCode', 'Customer ID', Icons.person_search_rounded, match: ['customerCode', 'customerId', 'customer.customerCode']);
const _fMode = RFilter('paymentMode', 'Payment Mode', Icons.account_balance_wallet_rounded,
    type: RFType.select, source: ROptions.paymentModes, match: ['paymentMode', 'mode'], exact: true);

const _views = [
  RView('Today', _todayView),
  RView('Last 7 Days', _last7),
  RView('This Month', _thisMonth),
  RView('Last Month', _lastMonth),
];
Map<String, String> _todayView() => {'fromDate': rDate(_today()), 'toDate': rDate(_today())};
Map<String, String> _last7() => _lastDays(7);

// ═══════════════════════ REGISTRY ═══════════════════════
class ReportRegistry {
  // ── 1. PAYOUT REPORT ──
  static final payout = ReportDefinition(
    id: 'payout',
    category: 'Payout Reports',
    route: '/admin/reports/payout',
    title: 'Payout Report',
    description: 'Closing-wise associate payouts with income, deductions and net payable.',
    icon: Icons.summarize_rounded,
    filters: const [_fPayoutNo, _fFrom, _fTo],
    views: _views,
    dateKeys: const ['closingDate', 'payoutDate', 'createdAt'],
    sources: const [RSource('/reports/payout-report'), RSource('/reports/payout'), RSource('/reports/payouts'), RSource('/monthly-payouts/admin')],
    kpis: [
      RKpi('Payouts', Icons.receipt_long_rounded, const Color(0xFF6B0F1A), (r, _) => '${r.length}'),
      RKpi('Gross Amount', Icons.trending_up_rounded, const Color(0xFF3F5E78), (r, _) => rShort(_sum(r, _gross))),
      RKpi('Deductions', Icons.remove_circle_outline_rounded, const Color(0xFFB4232C), (r, _) => rShort(_sum(r, _tds) + _sum(r, _admin))),
      RKpi('Net Payable', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, _net))),
    ],
    columns: const [
      RColumn('loginId', 'Login ID', ['loginId', 'associateCode', 'associateId'], pinned: true),
      RColumn('name', 'First Name', ['firstName', 'name', 'associateName']),
      RColumn('payoutNo', 'Payout No', ['payoutNo', 'payoutId', 'closingNo']),
      RColumn('closingDate', 'Closing Date', ['closingDate', 'payoutDate', 'createdAt'], type: RCType.date),
      RColumn('direct', 'Direct Income', _direct, type: RCType.money, total: true),
      RColumn('diff', 'Difference Income', _diff, type: RCType.money, total: true),
      RColumn('gross', 'Gross Amount', _gross, type: RCType.money, total: true),
      RColumn('tds', 'TDS Amount', _tds, type: RCType.money, total: true),
      RColumn('admin', 'Admin Charges', _admin, type: RCType.money, total: true),
      RColumn('net', 'Net Payable', _net, type: RCType.money, total: true),
    ],
    demo: () => _demoPayouts(),
  );

  // ── 2. DIRECT PAYOUT REPORT ──
  static final directPayout = ReportDefinition(
    id: 'direct-payout',
    category: 'Payout Reports',
    route: '/admin/reports/direct-payout',
    title: 'Direct Payout Report',
    description: 'Self & team business with direct / difference income per closing.',
    icon: Icons.handshake_rounded,
    filters: const [_fPayoutNo, _fFrom, _fTo],
    views: _views,
    dateKeys: const ['closingDate', 'payoutDate', 'createdAt'],
    sources: const [RSource('/reports/direct-payout-report'), RSource('/reports/direct-payout'), RSource('/monthly-payouts/admin')],
    kpis: [
      RKpi('Self Business', Icons.person_rounded, const Color(0xFF6B0F1A), (r, _) => rShort(_sum(r, _selfBiz))),
      RKpi('Team Business', Icons.groups_rounded, const Color(0xFF3F5E78), (r, _) => rShort(_sum(r, _teamBiz))),
      RKpi('Gross', Icons.trending_up_rounded, const Color(0xFFB7832F), (r, _) => rShort(_sum(r, _gross))),
      RKpi('Net Payable', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, _net))),
    ],
    columns: const [
      RColumn('assoc', 'Associate Details', ['associateName', 'name', 'firstName'], pinned: true),
      RColumn('loginId', 'Login ID', ['loginId', 'associateCode', 'associateId']),
      RColumn('payoutNo', 'Payout No', ['payoutNo', 'payoutId', 'closingNo']),
      RColumn('closingDate', 'Closing Date', ['closingDate', 'payoutDate', 'createdAt'], type: RCType.date),
      RColumn('self', 'Self Biz', _selfBiz, type: RCType.money, total: true),
      RColumn('team', 'Team Biz', _teamBiz, type: RCType.money, total: true),
      RColumn('direct', 'Direct Income', _direct, type: RCType.money, total: true),
      RColumn('diff', 'Difference Income', _diff, type: RCType.money, total: true),
      RColumn('gross', 'Gross', _gross, type: RCType.money, total: true),
      RColumn('tds', 'TDS', _tds, type: RCType.money, total: true, visible: false),
      RColumn('admin', 'Admin', _admin, type: RCType.money, total: true, visible: false),
      RColumn('net', 'Net Payable', _net, type: RCType.money, total: true),
    ],
    demo: () => _demoPayouts(),
  );

  // ── 3. MONTHLY PAYOUT REPORT ──
  static final monthlyPayout = ReportDefinition(
    id: 'monthly-payout',
    category: 'Payout Reports',
    route: '/admin/reports/monthly-payout',
    title: 'Monthly Payout Report',
    description: 'Month-wise commission closing for every associate.',
    icon: Icons.calendar_month_rounded,
    filters: const [
      _fAssoc,
      RFilter('month', 'Select Month', Icons.calendar_view_month_rounded, type: RFType.month, source: ROptions.months),
      RFilter('year', 'Select Year', Icons.event_note_rounded, type: RFType.year, source: ROptions.years),
    ],
    views: [
      RView('This Month', () => {'month': '${_today().month}', 'year': '${_today().year}'}),
      RView('Last Month', () {
        final d = DateTime(_today().year, _today().month - 1, 1);
        return {'month': '${d.month}', 'year': '${d.year}'};
      }),
    ],
    actions: const [
      RAction('go-pay', 'Go To Pay Payout', Icons.account_balance_wallet_rounded),
      RAction('run-closing', 'Run Payout Closing', Icons.autorenew_rounded),
    ],
    sources: const [RSource('/reports/monthly-payout-report'), RSource('/monthly-payouts/admin')],
    kpis: [
      RKpi('Associates', Icons.groups_rounded, const Color(0xFF6B0F1A), (r, _) => '${r.length}'),
      RKpi('Gross Income', Icons.trending_up_rounded, const Color(0xFF3F5E78), (r, _) => rShort(_sum(r, _gross))),
      RKpi('TDS', Icons.receipt_rounded, const Color(0xFFB4232C), (r, _) => rShort(_sum(r, _tds))),
      RKpi('Net Income', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, _net))),
    ],
    columns: const [
      RColumn('loginId', 'LoginID', ['loginId', 'associateCode', 'associateId'], pinned: true),
      RColumn('pk', 'PK_UserID', ['pkUserId', 'userId', 'associate._id', '_id'], visible: false),
      RColumn('name', 'Name', ['associateName', 'name', 'firstName']),
      RColumn('pct', 'Percentage', ['percentage', 'commissionPercent', 'levelPercent'], type: RCType.percent),
      RColumn('direct', 'DirectIncome', _direct, type: RCType.money, total: true),
      RColumn('diff', 'DifferenceIncome', _diff, type: RCType.money, total: true),
      RColumn('gross', 'GrossIncome', _gross, type: RCType.money, total: true),
      RColumn('proc', 'Processing', ['processing', 'processingCharge', 'adminCharge', 'adminChargeAmount'], type: RCType.money, total: true),
      RColumn('tds', 'TDS', _tds, type: RCType.money, total: true),
      RColumn('self', 'SelfBusiness', _selfBiz, type: RCType.money, total: true),
      RColumn('net', 'NetIncome', _net, type: RCType.money, total: true),
      RColumn('status', 'Status', ['status'], type: RCType.status),
    ],
    demo: () => _demoPayouts(),
  );

  // ── 4. CLUB INCOME STATEMENT ──
  static final clubIncome = ReportDefinition(
    id: 'club-income',
    category: 'Payout Reports',
    route: '/admin/reports/club-income',
    title: 'Associate Performance',
    description: 'Club qualification, team business, targets achieved and rewards earned.',
    icon: Icons.emoji_events_rounded,
    autoRun: true,
    filters: const [
      _fAssoc,
      _fFrom,
      _fTo,
      RFilter('club', 'Club Name', Icons.workspace_premium_rounded, match: ['clubName', 'club'])
    ],
    views: _views,
    dateKeys: const ['date', 'createdAt'],
    sources: const [RSource('/reports/club-income-statement'), RSource('/club-incomes')],
    kpis: [
      RKpi('Achievers', Icons.emoji_events_rounded, const Color(0xFF6B0F1A), (r, _) => '${r.length}'),
      RKpi('Total Income', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, ['income', 'amount', 'rewardAmount']))),
    ],
    columns: const [
      RColumn('assoc', 'Associate Info', ['associateInfo', 'associateName', 'name'], pinned: true),
      RColumn('loginId', 'Login ID', ['associateCode', 'loginId']),
      RColumn('club', 'Club Name', ['clubName', 'club']),
      RColumn('target', 'Target', ['target', 'targetAmount'], type: RCType.money),
      RColumn('high', 'Highest Team Biz', ['highestTeamBiz', 'highestLegBusiness'], type: RCType.money, total: true),
      RColumn('rest', 'Rest Biz', ['restBiz', 'otherLegBusiness'], type: RCType.money, total: true),
      RColumn('total', 'Total Team Biz', ['totalTeamBiz'], type: RCType.money, total: true),
      RColumn('income', 'Club Income', ['clubIncome', 'income', 'amount'], type: RCType.money, total: true),
      RColumn('reward', 'Reward', ['reward', 'rewardName']),
      RColumn('status', 'Status', ['status'], type: RCType.status),
    ],
    demo: () => [
      {
        'associateName': 'Aditya Kumar',
        'associateCode': 'DIR-533864',
        'clubName': 'Silver Club',
        'target': 2500000,
        'highestTeamBiz': 1400000,
        'restBiz': 1250000,
        'income': 25000,
        'reward': 'Goa Trip',
        'status': 'Achieved'
      },
      {
        'associateName': 'Rahul Singh',
        'associateCode': 'DIR-112233',
        'clubName': 'Gold Club',
        'target': 5000000,
        'highestTeamBiz': 2100000,
        'restBiz': 1600000,
        'income': 0,
        'reward': 'Bike',
        'status': 'In Progress'
      },
      {
        'associateName': 'Neha Verma',
        'associateCode': 'DIR-778899',
        'clubName': 'Silver Club',
        'target': 2500000,
        'highestTeamBiz': 1300000,
        'restBiz': 1350000,
        'income': 25000,
        'reward': 'Goa Trip',
        'status': 'Achieved'
      },
    ],
  );

  // ── 5. PAYMENT COLLECTION ──
  static final collection = ReportDefinition(
    id: 'collection',
    category: 'Collection Reports',
    route: '/admin/reports/collection',
    title: 'Payment Collection Report',
    description: 'All plot payments received with booking, customer and receipt details.',
    icon: Icons.collections_bookmark_rounded,
    filters: const [_fFrom, _fTo, _fSite, _fSector, _fBlock, _fPlot, _fAssoc, _fCust, _fMode],
    views: _views,
    exports: const ['CSV', 'Excel', 'Print'],
    dateKeys: const ['paymentDate', 'createdAt'],
    sources: [const RSource('/reports/payment-collection'), const RSource('/plot-payments', transform: _notCancelled)],
    kpis: [
      RKpi('Receipts', Icons.receipt_long_rounded, const Color(0xFF6B0F1A), (r, _) => '${r.length}'),
      RKpi('Collected', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, ['amount']))),
      RKpi('Cash', Icons.money_rounded, const Color(0xFFB7832F),
              (r, _) => rShort(_sum(r.where((x) => x.s(['paymentMode']).toLowerCase() == 'cash').toList(), ['amount']))),
      RKpi('Bank / Online', Icons.account_balance_rounded, const Color(0xFF3F5E78),
              (r, _) => rShort(_sum(r.where((x) => x.s(['paymentMode']).toLowerCase() != 'cash').toList(), ['amount']))),
    ],
    columns: const [
      RColumn('receipt', 'Receipt No', ['receiptNo', 'receiptNumber'], pinned: true),
      RColumn('date', 'Date', ['paymentDate', 'createdAt'], type: RCType.date),
      RColumn('booking', 'Booking No', ['bookingNo', 'bookingNumber', 'booking.bookingNumber']),
      RColumn('customer', 'Customer', ['customerInfo', 'customerName', 'customer.name']),
      RColumn('custId', 'Customer ID', ['customerCode', 'customer.customerCode'], visible: false),
      RColumn('assoc', 'Associate', ['associateInfo', 'associateName', 'associate.name']),
      RColumn('plot', 'Plot Info', ['plotInfo', 'plotNumber', 'plotNo', 'plot.plotNumber']),
      RColumn('site', 'Site', ['siteName', 'site', 'plot.siteName'], visible: false),
      RColumn('bankName', 'Bank', ['bankName'], visible: false),
      RColumn('type', 'Payment Type', ['paymentType'], visible: false),
      RColumn('mode', 'Mode', ['paymentMode']),
      RColumn('ref', 'Txn Ref', ['transactionRef', 'chequeNo'], visible: false),
      RColumn('amount', 'Amount', ['amount'], type: RCType.money, total: true),
      RColumn('status', 'Status', ['verificationStatus', 'status'], type: RCType.status),
    ],
    demo: () => _demoPayments(),
  );

  // ── 6. DUE INSTALLMENT STATEMENT ──
  static final dueInstallment = ReportDefinition(
    id: 'due-installment',
    category: 'Collection Reports',
    route: '/admin/reports/due-installment',
    title: 'Due Installment Statement',
    description: 'Bookings with pending balance and overdue installments.',
    icon: Icons.event_repeat_rounded,
    autoRun: true,
    filters: const [
      _fSite,
      _fSector,
      _fBlock,
      _fPlot,
      RFilter('person', 'Associate / Customer ID', Icons.badge_outlined,
          apiKey: 'partyId', match: ['associateCode', 'customerCode', 'customerId', 'associateId']),
      _fFrom,
      _fTo
    ],
    views: _views,
    dateKeys: const ['nextDueDate', 'dueDate', 'bookingDate'],
    sources: [const RSource('/reports/due-installment-statement'), const RSource('/bookings', transform: _dueFromBookings)],
    kpis: [
      RKpi('Total Due', Icons.account_balance_wallet_rounded, const Color(0xFF6B0F1A), (r, _) => rShort(_sum(r, _due))),
      RKpi('Accounts Due', Icons.people_alt_rounded, const Color(0xFF3F5E78), (r, _) => '${r.where((x) => x.n(_due) > 0).length}'),
      RKpi('Overdue Amount', Icons.warning_amber_rounded, const Color(0xFFB4232C),
              (r, _) => rShort(_sum(r.where((x) => x.s(['status']).toLowerCase().contains('overdue')).toList(), _due))),
      RKpi('Last Updated', Icons.update_rounded, const Color(0xFF2F7D52), (r, _) {
        final t = DateTime.now();
        return '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
      }),
    ],
    columns: const [
      RColumn('customer', 'Customer Info', ['customerInfo', 'customerName', 'customer.name'], pinned: true),
      RColumn('custId', 'Customer ID', ['customerCode', 'customerId'], visible: false),
      RColumn('assoc', 'Associate Info', ['associateInfo', 'associateName', 'associate.name']),
      RColumn('plot', 'Plot Info', ['plotInfo', 'plotNumber']),
      RColumn('booking', 'Booking No', ['bookingNo', 'bookingNumber']),
      RColumn('bdate', 'Booking Date', ['bookingDate'], type: RCType.date, visible: false),
      RColumn('total', 'Total Booking', ['totalAmount', 'netAmount', 'totalBooking'], type: RCType.money, total: true),
      RColumn('paid', 'Paid Amount', ['paidAmount', 'totalPaid'], type: RCType.money, total: true),
      RColumn('due', 'Due Amount', _due, type: RCType.money, total: true),
      RColumn('next', 'Next Due', ['nextDueDate', 'dueDate'], type: RCType.date, visible: false),
      RColumn('status', 'Status', ['status'], type: RCType.status),
    ],
    demo: () => _dueFromBookings(_demoBookings(), const {}),
  );

  // ── 7. BOUNCED CHEQUE ──
  static final chequeBounce = ReportDefinition(
    id: 'cheque-bounce',
    category: 'Collection Reports',
    route: '/admin/reports/cheque-bounce',
    title: 'Bounced Cheque Records',
    description: 'Cheque payments returned by the bank.',
    icon: Icons.money_off_rounded,
    autoRun: true,
    filters: const [
      _fSite,
      _fSector,
      _fBlock,
      _fPlot,
      _fAssoc,
      _fCust,
      RFilter('bookingNo', 'Booking No', Icons.receipt_long_outlined, match: ['bookingNo', 'bookingNumber']),
      RFilter('paymentType', 'Payment Type', Icons.category_rounded,
          type: RFType.select, source: ROptions.paymentTypes, match: ['paymentType'], exact: true),
      _fMode,
      _fFrom,
      _fTo,
    ],
    views: _views,
    dateKeys: const ['chequeDate', 'paymentDate', 'createdAt'],
    sources: [const RSource('/reports/bounced-cheques'), const RSource('/plot-payments', transform: _bouncedOnly)],
    kpis: [
      RKpi('Bounced Cheques', Icons.money_off_rounded, const Color(0xFFB4232C), (r, _) => '${r.length}'),
      RKpi('Bounced Amount', Icons.payments_rounded, const Color(0xFF6B0F1A), (r, _) => rShort(_sum(r, ['bouncedAmount', 'amount']))),
    ],
    columns: const [
      RColumn('holder', 'Plot Holder', ['plotHolder', 'customerName', 'customer.name'], pinned: true),
      RColumn('assoc', 'Associate', ['associate', 'associateName', 'associate.name']),
      RColumn('property', 'Property Info', ['propertyInfo', 'plotNumber']),
      RColumn('receipt', 'Receipt', ['receipt', 'receiptNo', 'receiptNumber']),
      RColumn('chequeDate', 'Cheque Date', ['chequeDate', 'paymentDate'], type: RCType.date),
      RColumn('bank', 'Bank Detail', ['bankDetail', 'bankName', 'chequeNo', 'transactionRef']),
      RColumn('status', 'Status', ['status', 'verificationStatus'], type: RCType.status),
      RColumn('amount', 'Bounced Amount', ['bouncedAmount', 'amount'], type: RCType.money, total: true),
    ],
    demo: () => _bouncedOnly(_demoPayments(), const {}),
  );

  // ── 8. BANK STATEMENT ──
  static final bankStatement = ReportDefinition(
    id: 'bank-statement',
    category: 'Finance Reports',
    route: '/admin/reports/bank-transactions',
    title: 'Bank Statement',
    description: 'Bank-wise credits, debits and running balance.',
    icon: Icons.account_balance_rounded,
    filters: const [
      RFilter('bank', 'Select Bank', Icons.account_balance_rounded,
          type: RFType.select, source: ROptions.banks, apiKey: 'bankId', match: ['bankName', 'bank', 'debitBank']),
      _fFrom,
      _fTo,
    ],
    views: _views,
    dateKeys: const ['date', 'transactionDate', 'createdAt'],
    sources: [
      const RSource('/reports/bank-statement'),
      const RSource('/reports/bank-statement-report'),
      const RSource('/accounts/day-book', listKeys: ['transactions'], transform: _runningBalance)
    ],
    kpis: [
      RKpi('Credit (In)', Icons.south_west_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, _cr))),
      RKpi('Debit (Out)', Icons.north_east_rounded, const Color(0xFFB4232C), (r, _) => rShort(_sum(r, _dr))),
      RKpi('Closing Balance', Icons.account_balance_wallet_rounded, const Color(0xFF6B0F1A),
              (r, _) => r.isEmpty ? '₹0' : rShort(r.last.n(['balance', 'runningBalance']))),
    ],
    columns: const [
      RColumn('date', 'Date', ['date', 'transactionDate', 'createdAt'], type: RCType.date, pinned: true),
      RColumn('ref', 'Ref/Trans No', ['transactionRef', 'refNo', 'receiptNo']),
      RColumn('narration', 'Particulars / Narration', ['narration', 'particulars', 'remarks', 'name']),
      RColumn('mode', 'Mode', ['paymentMode', 'mode']),
      RColumn('bank', 'Bank', ['bankName', 'bank', 'debitBank']),
      RColumn('cr', 'Credit (In)', _cr, type: RCType.money, total: true),
      RColumn('dr', 'Debit (Out)', _dr, type: RCType.money, total: true),
      RColumn('bal', 'Balance', ['balance', 'runningBalance'], type: RCType.money),
    ],
    demo: () => _runningBalance([
      {
        'date': rDate(_today().subtract(const Duration(days: 3))),
        'transactionRef': 'UTR88123',
        'narration': 'Plot payment A-101',
        'paymentMode': 'NEFT',
        'bankName': 'HDFC Bank',
        'credit': 200000
      },
      {
        'date': rDate(_today().subtract(const Duration(days: 2))),
        'transactionRef': 'CHQ00451',
        'narration': 'Payout release DIR-533864',
        'paymentMode': 'Cheque',
        'bankName': 'HDFC Bank',
        'debit': 11625
      },
      {
        'date': rDate(_today().subtract(const Duration(days: 1))),
        'transactionRef': 'UPI7781',
        'narration': 'EMI G-7',
        'paymentMode': 'UPI',
        'bankName': 'HDFC Bank',
        'credit': 50000
      },
      {
        'date': rDate(_today()),
        'transactionRef': 'EXP-0007',
        'narration': 'Office rent',
        'paymentMode': 'Bank Transfer',
        'bankName': 'HDFC Bank',
        'debit': 18000
      },
    ], const {}),
  );

  // ── 9. SELF & TEAM BUSINESS ──
  static final selfTeam = ReportDefinition(
    id: 'self-team-business',
    category: 'Business Reports',
    route: '/admin/reports/self-team-business',
    title: 'Self & Team Business',
    description: 'Business volume of an associate and their team, booking-wise.',
    icon: Icons.groups_rounded,
    filters: const [_fAssoc, _fFrom, _fTo],
    views: _views,
    exports: const ['Excel', 'CSV', 'Print'],
    dateKeys: const ['bookingDate', 'createdAt'],
    sources: [const RSource('/reports/self-team-business'), const RSource('/bookings', transform: _bookingRows)],
    kpis: [
      RKpi('Associate', Icons.person_rounded, const Color(0xFF6B0F1A),
              (r, f) => (f['associateCode'] ?? '').isEmpty ? 'All' : f['associateCode']!.toUpperCase()),
      RKpi('Total Business Volume', Icons.stacked_bar_chart_rounded, const Color(0xFF3F5E78), (r, _) => rShort(_sum(r, _netPlot))),
      RKpi('Associate Turnover', Icons.trending_up_rounded, const Color(0xFFB7832F), (r, f) {
        final c = (f['associateCode'] ?? '').toLowerCase();
        final self = c.isEmpty ? r : r.where((x) => x.s(['associateCode', 'associateId']).toLowerCase() == c).toList();
        return rShort(_sum(self, ['paidAmount', 'totalPaid']));
      }),
      RKpi('Total Combined Turnover', Icons.payments_rounded, const Color(0xFF2F7D52), (r, _) => rShort(_sum(r, ['paidAmount', 'totalPaid']))),
    ],
    columns: const [
      RColumn('booking', 'Booking No', ['bookingNo', 'bookingNumber'], pinned: true),
      RColumn('date', 'Booking Date', ['bookingDate', 'createdAt'], type: RCType.date),
      RColumn('customer', 'Customer Details', ['customerDetails', 'customerName', 'customer.name']),
      RColumn('assoc', 'Associate', ['associateCode', 'associateName', 'associate.name']),
      RColumn('site', 'Project / Site', ['projectSite', 'siteName', 'plot.siteName']),
      RColumn('plot', 'Plot Details', ['plotDetails', 'plotInfo', 'plotNumber']),
      RColumn('net', 'Net Plot Amount', _netPlot, type: RCType.money, total: true),
      RColumn('paid', 'Total Paid', ['totalPaid', 'paidAmount'], type: RCType.money, total: true),
      RColumn('pct', 'Paid % / Status', ['paidPctStatus', 'paidPercent']),
      RColumn('status', 'Status', ['status'], type: RCType.status),
    ],
    breakdown: const RBreakdown(
      'Associate Breakdown',
      ['associateCode', 'associateName'],
      [
        RColumn('assoc', 'Associate', ['associateName'], pinned: true),
        RColumn('code', 'Associate ID', ['associateCode']),
        RColumn('desig', 'Designation', ['designation']),
        RColumn('rel', 'Relation', ['relation']),
        RColumn('count', 'Bookings', ['bookingsCount', 'count'], type: RCType.number, total: true),
        RColumn('business', 'Total Plot Value', ['totalPlotValue', 'business'], type: RCType.money, total: true),
        RColumn('paid', 'Total Paid', ['totalPaid', 'paid'], type: RCType.money, total: true),
        RColumn('due', 'Balance Due', ['balanceDue'], type: RCType.money, total: true),
        RColumn('pct', 'Paid %', ['pct'], type: RCType.percent, visible: false),
      ],
      _assocBreakdown,
    ),
    demo: () => _bookingRows(_demoBookings(), const {}),
  );

  // ── 10. PROJECT-WISE PLOT COUNT ──
  static final plotCount = ReportDefinition(
    id: 'plot-count',
    category: 'Inventory Reports',
    route: '/admin/reports/plot-count',
    title: 'Project Plot Summary',
    description: 'Booked, registered, allotted, hold and available plots with area per project.',
    icon: Icons.pie_chart_rounded,
    autoRun: true,
    exports: const ['CSV', 'Excel', 'Print'],
    sources: [
      const RSource('/reports/project-plot-summary'),
      const RSource('/plots/inventory', fixedQuery: {'status': 'all'}, transform: _groupPlots)
    ],
    kpis: [
      RKpi('Projects', Icons.location_city_rounded, const Color(0xFF6B0F1A), (r, _) => '${r.length}'),
      RKpi('Total Plots', Icons.grid_on_rounded, const Color(0xFF3F5E78), (r, _) => _sum(r, ['totalPlots']).round().toString()),
      RKpi('Available', Icons.check_circle_rounded, const Color(0xFF2F7D52), (r, _) => _sum(r, ['availablePlots']).round().toString()),
      RKpi('Booked', Icons.bookmark_added_rounded, const Color(0xFFB7832F), (r, _) => _sum(r, ['bookedPlots']).round().toString()),
    ],
    columns: const [
      RColumn('project', 'Project', ['projectName', 'project', 'siteName'], pinned: true),
      RColumn('bp', 'Plots', ['bookedPlots'], type: RCType.number, total: true, group: 'Booked'),
      RColumn('ba', 'Area', ['bookedArea'], type: RCType.number, total: true, group: 'Booked'),
      RColumn('rp', 'Plots', ['registeredPlots'], type: RCType.number, total: true, group: 'Registered'),
      RColumn('ra', 'Area', ['registeredArea'], type: RCType.number, total: true, group: 'Registered'),
      RColumn('ap', 'Plots', ['allottedPlots'], type: RCType.number, total: true, group: 'Allotted'),
      RColumn('aa', 'Area', ['allottedArea'], type: RCType.number, total: true, group: 'Allotted'),
      RColumn('hp', 'Plots', ['holdPlots'], type: RCType.number, total: true, group: 'Hold'),
      RColumn('ha', 'Area', ['holdArea'], type: RCType.number, total: true, group: 'Hold'),
      RColumn('vp', 'Plots', ['availablePlots'], type: RCType.number, total: true, group: 'Available'),
      RColumn('va', 'Area', ['availableArea'], type: RCType.number, total: true, group: 'Available'),
      RColumn('tp', 'Plots', ['totalPlots'], type: RCType.number, total: true, group: 'Total'),
      RColumn('ta', 'Area', ['totalArea'], type: RCType.number, total: true, group: 'Total'),
    ],
    demo: () => _groupPlots([
      for (var i = 0; i < 46; i++)
        {
          'siteName': i < 26 ? 'Ayodhya Dham' : 'Green Valley',
          'plotSize': i.isEven ? 1000 : 1500,
          'status': ['Available', 'Booked', 'Registered', 'Allotted', 'Hold', 'Available'][i % 6],
        }
    ], const {}),
  );

  static final all = <ReportDefinition>[
    payout,
    directPayout,
    monthlyPayout,
    clubIncome,
    collection,
    dueInstallment,
    chequeBounce,
    bankStatement,
    selfTeam,
    plotCount,
  ];

  static String monthName(int m) => _monthNames[m - 1];
  static List<String> get monthNames => _monthNames;
}

// ── key groups ──
const _direct = ['directIncome', 'direct', 'directCommission'];
const _diff = ['differenceIncome', 'difference', 'diffIncome', 'levelIncome'];
const _gross = ['grossAmount', 'grossIncome', 'grossCommission', 'gross'];
const _tds = ['tdsAmount', 'tds'];
const _admin = ['adminCharges', 'adminCharge', 'adminChargeAmount', 'admin'];
const _net = ['netPayable', 'netPayableAmount', 'netIncome', 'netPayout', 'payableAmount'];
const _selfBiz = ['selfBusiness', 'selfBiz', 'customerPaid', 'businessAmount'];
const _teamBiz = ['teamBusiness', 'teamBiz'];
const _due = ['dueAmount', 'balanceAmount', 'balance'];
const _cr = ['credit', 'creditAmount', 'creditIn'];
const _dr = ['debit', 'debitAmount', 'debitOut'];
const _netPlot = ['netPlotAmount', 'totalAmount', 'netAmount'];

// ── transforms ──
List<Map<String, dynamic>> _notCancelled(List<Map<String, dynamic>> rows, Map<String, String> f) =>
    rows.where((r) => !bkStr(r, ['status']).toLowerCase().contains('cancel')).toList();

List<Map<String, dynamic>> _bouncedOnly(List<Map<String, dynamic>> rows, Map<String, String> f) => [
  for (final r in rows)
    if ('${bkStr(r, ['status'])} ${bkStr(r, ['verificationStatus'])} ${bkStr(r, ['chequeStatus'])}'.toLowerCase().contains('bounce'))
      {
        ...r,
        'propertyInfo': [
          bkStr(r, ['siteName', 'site']),
          'Plot ${bkStr(r, ['plotNumber'])}'
        ].where((x) => x.trim().isNotEmpty).join(' • '),
        'bouncedAmount': bkNum(r, ['bouncedAmount', 'amount']),
      }
];

String _plotInfo(Map r) => [
  bkStr(r, ['siteName', 'plot.siteName']),
  bkStr(r, ['sectorName', 'plot.sectorName']),
  bkStr(r, ['blockName', 'plot.blockName']),
  if (bkStr(r, ['plotNumber', 'plot.plotNumber']).isNotEmpty) 'Plot ${bkStr(r, ['plotNumber', 'plot.plotNumber'])}',
].where((x) => x.isNotEmpty).join(' • ');

List<Map<String, dynamic>> _bookingRows(List<Map<String, dynamic>> rows, Map<String, String> f) => [
  for (final r in rows)
    if (!bkStr(r, ['status']).toLowerCase().contains('cancel'))
          () {
        final total = bkNum(r, _netPlot);
        final paid = bkNum(r, ['paidAmount', 'totalPaid']);
        return {
          ...r,
          'plotInfo': _plotInfo(r),
          'netPlotAmount': total,
          'paidAmount': paid,
          'paidPercent': total <= 0 ? 0 : (paid / total * 100),
        };
      }()
];

List<Map<String, dynamic>> _dueFromBookings(List<Map<String, dynamic>> rows, Map<String, String> f) {
  final now = DateTime.now();
  final out = <Map<String, dynamic>>[];
  for (final r in _bookingRows(rows, f)) {
    final total = bkNum(r, _netPlot);
    final paid = bkNum(r, ['paidAmount']);
    var due = bkNum(r, ['balanceAmount', 'dueAmount']);
    if (due <= 0) due = total - paid;
    if (due <= 0) continue;
    final next = DateTime.tryParse(bkStr(r, ['nextDueDate', 'dueDate']));
    out.add({...r, 'dueAmount': due, 'status': next != null && next.isBefore(now) ? 'Overdue' : 'Due'});
  }
  return out;
}

List<Map<String, dynamic>> _runningBalance(List<Map<String, dynamic>> rows, Map<String, String> f) {
  final sorted = [...rows]
    ..sort((a, b) => bkStr(a, ['date', 'transactionDate', 'createdAt']).compareTo(bkStr(b, ['date', 'transactionDate', 'createdAt'])));
  var bal = 0.0;
  return [
    for (final r in sorted)
          () {
        bal += bkNum(r, _cr) - bkNum(r, _dr);
        return {
          ...r,
          'balance': bkNum(r, ['balance', 'runningBalance']) != 0 ? bkNum(r, ['balance', 'runningBalance']) : bal
        };
      }()
  ];
}

double _area(Map r) {
  final a = bkNum(r, ['area', 'plotArea', 'areaSqFt', 'totalArea']);
  if (a > 0) return a;
  final s = bkStr(r, ['plotSize', 'size']);
  final dims = RegExp(r'(\d+(?:\.\d+)?)\s*[xX*×]\s*(\d+(?:\.\d+)?)').firstMatch(s);
  if (dims != null) return double.parse(dims[1]!) * double.parse(dims[2]!);
  return double.tryParse(s.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
}

List<Map<String, dynamic>> _groupPlots(List<Map<String, dynamic>> rows, Map<String, String> f) {
  final g = <String, Map<String, dynamic>>{};
  for (final r in rows) {
    final site = bkStr(r, ['siteName', 'projectName', 'site', 'project']);
    final m = g.putIfAbsent(site.isEmpty ? 'Unassigned' : site, () => {'project': site.isEmpty ? 'Unassigned' : site, 'totalPlots': 0.0});
    final st = bkStr(r, ['status', 'plotStatus']).toLowerCase();
    final k = st.contains('regist')
        ? 'registered'
        : st.contains('allot')
        ? 'allotted'
        : st.contains('hold')
        ? 'hold'
        : st.contains('book') || st.contains('sold')
        ? 'booked'
        : 'available';
    m['${k}Plots'] = ((m['${k}Plots'] ?? 0.0) as double) + 1;
    m['${k}Area'] = ((m['${k}Area'] ?? 0.0) as double) + _area(r);
    m['totalPlots'] = (m['totalPlots'] as double) + 1;
  }
  return g.values.toList();
}

List<Map<String, dynamic>> _assocBreakdown(List<ReportRow> rows) {
  final g = <String, Map<String, dynamic>>{};
  for (final r in rows) {
    final code = r.s(['associateCode', 'associateId']);
    final m = g.putIfAbsent(
        code.isEmpty ? r.s(['associateName']) : code,
            () => {
          'associateCode': code,
          'associateName': r.s(['associateName', 'associate.name']),
          'count': 0.0,
          'business': 0.0,
          'paid': 0.0
        });
    m['count'] = (m['count'] as double) + 1;
    m['business'] = (m['business'] as double) + r.n(_netPlot);
    m['paid'] = (m['paid'] as double) + r.n(['paidAmount', 'totalPaid']);
  }
  for (final m in g.values) {
    final b = m['business'] as double;
    m['pct'] = b <= 0 ? 0 : (m['paid'] as double) / b * 100;
  }
  return g.values.toList()..sort((a, b) => (b['business'] as double).compareTo(a['business'] as double));
}

// ── demo data (only shown when the backend route does not exist yet) ──
List<Map<String, dynamic>> _demoPayouts() {
  final t = DateTime.now();
  final people = [
    ('DIR-533864', 'Aditya Kumar', 9.0),
    ('DIR-112233', 'Rahul Singh', 7.0),
    ('DIR-778899', 'Neha Verma', 12.0),
    ('DIR-445566', 'Vikas Yadav', 5.0)
  ];
  return [
    for (var i = 0; i < people.length; i++)
          () {
        final self = 250000.0 * (i + 1);
        final direct = self * people[i].$3 / 100;
        final diff = 1500.0 * i;
        final gross = direct + diff;
        final tds = gross * 0.05;
        final admin = gross * 0.02;
        return {
          'loginId': people[i].$1,
          'associateCode': people[i].$1,
          'associateName': people[i].$2,
          'payoutNo': 'PAY-00${11 + i}',
          'closingDate': rDate(DateTime(t.year, t.month, 1).subtract(const Duration(days: 1))),
          'month': '${t.month}',
          'year': '${t.year}',
          'percentage': people[i].$3,
          'selfBusiness': self,
          'teamBusiness': self * 2.4,
          'directIncome': direct,
          'differenceIncome': diff,
          'grossAmount': gross,
          'tdsAmount': tds,
          'adminCharges': admin,
          'processing': admin,
          'netPayable': gross - tds - admin,
          'status': i.isEven ? 'Paid' : 'Payable',
        };
      }()
  ];
}

List<Map<String, dynamic>> _demoPayments() {
  final t = DateTime.now();
  return [
    {
      'receiptNo': 'RCP-0001',
      'paymentDate': rDate(t.subtract(const Duration(days: 1))),
      'bookingNo': 'BK-1001',
      'customerName': 'Ramesh Kumar',
      'customerCode': 'CUS-1001',
      'associateName': 'Aditya Kumar',
      'associateCode': 'DIR-533864',
      'siteName': 'Ayodhya Dham',
      'sectorName': 'Sector A',
      'blockName': 'Block 1',
      'plotNumber': 'A-101',
      'paymentType': 'Booking Amount',
      'paymentMode': 'NEFT',
      'bankName': 'SBI',
      'amount': 200000,
      'verificationStatus': 'Verified'
    },
    {
      'receiptNo': 'RCP-0002',
      'paymentDate': rDate(t),
      'bookingNo': 'BK-1002',
      'customerName': 'Sita Devi',
      'customerCode': 'CUS-2002',
      'associateName': 'Rahul Singh',
      'associateCode': 'DIR-112233',
      'siteName': 'Green Valley',
      'sectorName': 'Sector B',
      'blockName': 'Block 2',
      'plotNumber': 'G-7',
      'paymentType': 'EMI Installment',
      'paymentMode': 'Cash',
      'amount': 50000,
      'verificationStatus': 'Pending'
    },
    {
      'receiptNo': 'RCP-0003',
      'paymentDate': rDate(t.subtract(const Duration(days: 4))),
      'bookingNo': 'BK-1003',
      'customerName': 'Mohan Lal',
      'customerCode': 'CUS-3003',
      'associateName': 'Neha Verma',
      'associateCode': 'DIR-778899',
      'siteName': 'Ayodhya Dham',
      'sectorName': 'Sector A',
      'blockName': 'Block 3',
      'plotNumber': 'A-215',
      'paymentType': 'EMI Installment',
      'paymentMode': 'Cheque',
      'chequeNo': '004512',
      'chequeDate': rDate(t.subtract(const Duration(days: 4))),
      'bankName': 'PNB',
      'amount': 35000,
      'status': 'Bounced',
      'verificationStatus': 'Bounced'
    },
  ];
}

List<Map<String, dynamic>> _demoBookings() {
  final t = DateTime.now();
  return [
    {
      'bookingNumber': 'BK-1001',
      'bookingDate': rDate(t.subtract(const Duration(days: 40))),
      'customerName': 'Ramesh Kumar',
      'customerCode': 'CUS-1001',
      'associateName': 'Aditya Kumar',
      'associateCode': 'DIR-533864',
      'siteName': 'Ayodhya Dham',
      'sectorName': 'Sector A',
      'plotNumber': 'A-101',
      'totalAmount': 1200000,
      'paidAmount': 450000,
      'nextDueDate': rDate(t.subtract(const Duration(days: 5))),
      'status': 'Booked'
    },
    {
      'bookingNumber': 'BK-1002',
      'bookingDate': rDate(t.subtract(const Duration(days: 20))),
      'customerName': 'Sita Devi',
      'customerCode': 'CUS-2002',
      'associateName': 'Rahul Singh',
      'associateCode': 'DIR-112233',
      'siteName': 'Green Valley',
      'sectorName': 'Sector B',
      'plotNumber': 'G-7',
      'totalAmount': 800000,
      'paidAmount': 250000,
      'nextDueDate': rDate(t.add(const Duration(days: 10))),
      'status': 'Booked'
    },
    {
      'bookingNumber': 'BK-1003',
      'bookingDate': rDate(t.subtract(const Duration(days: 8))),
      'customerName': 'Mohan Lal',
      'customerCode': 'CUS-3003',
      'associateName': 'Aditya Kumar',
      'associateCode': 'DIR-533864',
      'siteName': 'Ayodhya Dham',
      'sectorName': 'Sector A',
      'plotNumber': 'A-215',
      'totalAmount': 950000,
      'paidAmount': 950000,
      'status': 'Completed'
    },
  ];
}
