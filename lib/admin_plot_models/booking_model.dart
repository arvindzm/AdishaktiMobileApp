library;

/// Plot Booking Record Model for Adi Shakti Plot Module.

class PlotBookingRecord {
  final String id;
  final String bookingNumber; // e.g. BK-2025-101
  String customerId;
  String customerName;
  String associateId;
  String associateName;
  String siteName;
  String sectorName;
  String blockName;
  String plotNumber;
  double plotRate;
  double plotArea;
  double netPlotAmount;
  double discountAmount;
  double bookingAmount;
  String bookingDate;
  String paymentMode;
  String paymentPlan;
  int numberOfEmis;
  String status; // 'Active', 'Cancelled', 'Registered', 'On Hold'

  PlotBookingRecord({
    required this.id,
    required this.bookingNumber,
    required this.customerId,
    required this.customerName,
    required this.associateId,
    required this.associateName,
    required this.siteName,
    required this.sectorName,
    required this.blockName,
    required this.plotNumber,
    required this.plotRate,
    required this.plotArea,
    required this.netPlotAmount,
    this.discountAmount = 0.0,
    required this.bookingAmount,
    required this.bookingDate,
    required this.paymentMode,
    this.paymentPlan = 'EMI Plan',
    this.numberOfEmis = 12,
    this.status = 'Active',
  });

  double get totalAmount => netPlotAmount - discountAmount;

  factory PlotBookingRecord.fromJson(Map<String, dynamic> json) {
    return PlotBookingRecord(
      id: json['id'] as String? ?? '',
      bookingNumber: json['bookingNumber'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      associateId: json['associateId'] as String? ?? '',
      associateName: json['associateName'] as String? ?? '',
      siteName: json['siteName'] as String? ?? '',
      sectorName: json['sectorName'] as String? ?? '',
      blockName: json['blockName'] as String? ?? '',
      plotNumber: json['plotNumber'] as String? ?? '',
      plotRate: (json['plotRate'] as num?)?.toDouble() ?? 0.0,
      plotArea: (json['plotArea'] as num?)?.toDouble() ?? 0.0,
      netPlotAmount: (json['netPlotAmount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      bookingAmount: (json['bookingAmount'] as num?)?.toDouble() ?? 0.0,
      bookingDate: json['bookingDate'] as String? ?? '',
      paymentMode: json['paymentMode'] as String? ?? 'RTGS/NEFT',
      paymentPlan: json['paymentPlan'] as String? ?? 'EMI Plan',
      numberOfEmis: json['numberOfEmis'] as int? ?? 12,
      status: json['status'] as String? ?? 'Active',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bookingNumber': bookingNumber,
    'customerId': customerId,
    'customerName': customerName,
    'associateId': associateId,
    'associateName': associateName,
    'siteName': siteName,
    'sectorName': sectorName,
    'blockName': blockName,
    'plotNumber': plotNumber,
    'plotRate': plotRate,
    'plotArea': plotArea,
    'netPlotAmount': netPlotAmount,
    'discountAmount': discountAmount,
    'bookingAmount': bookingAmount,
    'bookingDate': bookingDate,
    'paymentMode': paymentMode,
    'paymentPlan': paymentPlan,
    'numberOfEmis': numberOfEmis,
    'status': status,
  };
}

// ════════════════════════════════════════════════════════════════════
//  LIVE API helpers (GET/POST /api/bookings ...)
// ════════════════════════════════════════════════════════════════════

/// Reads the first non-empty value among [keys] (also looks inside nested maps like `customer`, `plot`).
String bkStr(Map j, List<String> keys) {
  for (final k in keys) {
    final parts = k.split('.');
    dynamic v = j;
    for (final p in parts) {
      v = v is Map ? v[p] : null;
    }
    if (v != null && v is! Map && v is! List && v.toString().trim().isNotEmpty) return v.toString().trim();
  }
  return '';
}

double bkNum(Map j, List<String> keys) {
  final s = bkStr(j, keys).replaceAll(RegExp(r'[^0-9.\-]'), '');
  return double.tryParse(s) ?? 0;
}

/// "2026-12-01T00:00:00Z" -> "01/12/2026"
String bkDate(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
  return m == null ? s : '${m[3]}/${m[2]}/${m[1]}';
}

/// A booking as returned by the backend (field names are read flexibly).
class BookingApiRecord {
  final String id;
  final String bookingNumber;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String associateId;
  final String associateName;
  final String siteName;
  final String sectorName;
  final String blockName;
  final String plotNumber;
  final String plotSize;
  final double totalAmount;
  final double bookingAmount;
  final double paidAmount;
  final double balanceAmount;
  final String bookingDate;
  final String paymentMode;
  final String paymentPlan;
  final int emiMonths;
  final double emiAmount;
  final String status;
  final Map<String, dynamic> raw;

  BookingApiRecord({
    required this.id,
    required this.bookingNumber,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.associateId,
    required this.associateName,
    required this.siteName,
    required this.sectorName,
    required this.blockName,
    required this.plotNumber,
    required this.plotSize,
    required this.totalAmount,
    required this.bookingAmount,
    required this.paidAmount,
    required this.balanceAmount,
    required this.bookingDate,
    required this.paymentMode,
    required this.paymentPlan,
    required this.emiMonths,
    required this.emiAmount,
    required this.status,
    required this.raw,
  });

  bool get isCancelled => status.toLowerCase().contains('cancel');

  String get plotId => bkStr(raw, ['plotId', 'plot.id']);
  String get debitToBank => bkStr(raw, ['bankName', 'debitToBank']);
  String get bankId => bkStr(raw, ['bankId']);
  String get customerMongoId => bkStr(raw, ['customerId', 'customer._id', 'customer.id']);
  String get associateMongoId => bkStr(raw, ['associateId', 'associate._id', 'associate.id']);

  /// EMIs already paid (backend keeps emiPaidCount + emiHistory)
  int get emiPaidCount {
    final n = bkNum(raw, ['emiPaidCount']).round();
    final h = raw['emiHistory'];
    return n > 0 ? n : (h is List ? h.length : 0);
  }

  /// All payments of this booking (each has a receiptNo)
  List<Map<String, dynamic>> get payments {
    final p = raw['payments'];
    return p is List
        ? [
      for (final e in p)
        if (e is Map) Map<String, dynamic>.from(e)
    ]
        : const [];
  }

  /// Installment plan: from the server if it has one, otherwise built the same way the website does
  /// (No of EMI, already-paid count and the balance after the booking amount).
  List<EmiInstallment> emiPlan([List<EmiInstallment> fromServer = const []]) {
    if (fromServer.isNotEmpty) return fromServer;
    final n = emiMonths;
    if (n <= 0) return const [];
    final history = raw['emiHistory'] is List ? (raw['emiHistory'] as List).whereType<Map>().toList() : <Map>[];
    final paidNos = {
      for (final h in history) bkNum(h, ['installmentNo']).round()
    };
    final paidCount = emiPaidCount;
    final afterBooking = (totalAmount - bookingAmount).clamp(0, double.infinity).toDouble();
    final monthly = emiAmount > 0 ? emiAmount : (afterBooking / n).roundToDouble();
    DateTime start;
    try {
      start = DateTime.parse(bkStr(raw, ['bookingDate', 'createdAt']).split('T').first);
    } catch (_) {
      start = DateTime.now();
    }
    String fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final now = DateTime.now();
    return [
      for (var i = 1; i <= n; i++)
            () {
          final due = DateTime(start.year, start.month + i, start.day);
          final paid = paidNos.contains(i) || (paidNos.isEmpty && i <= paidCount);
          Map? h;
          for (final x in history) {
            if (bkNum(x, ['installmentNo']).round() == i) h = x;
          }
          return EmiInstallment(
            installmentNo: i,
            dueDate: fmt(due),
            amount: monthly,
            paidAmount: paid ? (h == null ? monthly : bkNum(h, ['amount'])) : 0,
            status: paid ? 'Paid' : (due.isBefore(now) ? 'Overdue' : 'Due'),
            paidDate: h == null ? '' : bkDate(bkStr(h, ['paymentDate'])),
          );
        }(),
    ];
  }

  factory BookingApiRecord.fromApi(Map j) {
    final total = bkNum(j, ['netAmount', 'netPlotAmount', 'totalAmount', 'totalCost', 'plotAmount', 'amount', 'plot.totalCost']);
    final booking = bkNum(j, ['bookingAmount', 'bookingPayAmount', 'downPayment']);
    var paid = bkNum(j, ['paidAmount', 'totalPaid', 'amountPaid', 'receivedAmount']);
    if (paid == 0) paid = booking;
    var bal = bkNum(j, ['balanceAmount', 'balance', 'dueAmount', 'remainingAmount', 'outstandingAmount']);
    if (bal == 0 && total > 0) bal = (total - paid).clamp(0, double.infinity).toDouble();
    return BookingApiRecord(
      id: bkStr(j, ['id', '_id', 'bookingId']),
      bookingNumber: bkStr(j, ['bookingNumber', 'bookingNo', 'bookingCode', 'bookingId', 'code', 'id']),
      customerId: bkStr(j, ['customerCode', 'customerId', 'customer.customerId', 'customer.customerCode', 'customer.id']),
      customerName: bkStr(j, ['customerName', 'customer.fullName', 'customer.name', 'customer.firstName']),
      customerMobile: bkStr(j, ['customerMobile', 'mobile', 'customer.mobile', 'customer.mobileNo']),
      associateId: bkStr(j, ['associateCode', 'associateId', 'associate.loginId', 'associate.associateId']),
      associateName: bkStr(j, ['associateName', 'associate.fullName', 'associate.name']),
      siteName: bkStr(j, ['siteName', 'projectName', 'site', 'project.name', 'plot.siteName']),
      sectorName: bkStr(j, ['sectorName', 'sector', 'plot.sectorName']),
      blockName: bkStr(j, ['blockName', 'block', 'plot.blockName']),
      plotNumber: bkStr(j, ['plotNumber', 'plotNo', 'plot.plotNumber', 'plot.number']),
      plotSize: bkStr(j, ['plotSizeLabel', 'plotSize', 'size', 'plot.plotSizeLabel']),
      totalAmount: total,
      bookingAmount: booking,
      paidAmount: paid,
      balanceAmount: bal,
      bookingDate: bkDate(bkStr(j, ['bookingDate', 'date', 'createdAt'])),
      paymentMode: bkStr(j, ['paymentMode', 'mode']),
      paymentPlan: bkStr(j, ['paymentPlan', 'plan', 'paymentType']),
      emiMonths: bkNum(j, ['numberOfEmis', 'emiMonths', 'tenure', 'installments', 'noOfEmi']).round(),
      emiAmount: bkNum(j, ['emiAmount', 'monthlyEmi', 'installmentAmount']),
      status: bkStr(j, ['status', 'bookingStatus']).isEmpty ? 'Active' : bkStr(j, ['status', 'bookingStatus']),
      raw: Map<String, dynamic>.from(j),
    );
  }
}

/// One plot from GET /masters/plots, used in the booking form.
class BookingPlot {
  final String id;
  final String projectId;
  final String siteName;
  final String sectorName;
  final String blockName;
  final String plotNumber;
  final String sizeLabel;
  final double area;
  final double rate;
  final double plcAmount;
  final double totalCost;
  final String plcNames;
  final String status;
  final Map<String, dynamic> raw;

  BookingPlot({
    required this.id,
    required this.projectId,
    required this.siteName,
    required this.sectorName,
    required this.blockName,
    required this.plotNumber,
    required this.sizeLabel,
    required this.area,
    required this.rate,
    required this.plcAmount,
    required this.totalCost,
    required this.plcNames,
    required this.status,
    this.raw = const {},
  });

  bool get isAvailable {
    final s = status.toLowerCase();
    return s.isEmpty || s == 'available' || s == 'open' || s == 'vacant';
  }

  factory BookingPlot.fromApi(Map j) {
    final area = bkNum(j, ['areaSqFt', 'plotArea', 'area', 'totalArea']);
    final rate = bkNum(j, ['plotRate', 'rate', 'ratePerUnit']);
    final basic = bkNum(j, ['plotAmount', 'basicAmount']) > 0 ? bkNum(j, ['plotAmount', 'basicAmount']) : area * rate;
    var total = bkNum(j, ['totalCost', 'totalPrice', 'price', 'totalAmount', 'netAmount']);
    if (total == 0) total = basic;
    final plc = (total - basic) > 0 ? total - basic : bkNum(j, ['plcAmount', 'plcCharge']);
    // applicablePlcs: ["Corner", ...] or [{name: ...}]
    var plcNames = bkStr(j, ['plcNames', 'plcName']);
    final ap = j['applicablePlcs'];
    if (plcNames.isEmpty && ap is List) {
      plcNames = ap.map((e) => e is Map ? bkStr(e, ['name', 'plcName']) : '$e').where((x) => x.isNotEmpty).join(', ');
    }
    // plotSize is a label like "20 × 40 Feet = 800 Sq/Ft" in the new API (an id in the old one)
    var size = bkStr(j, ['plotSizeLabel', 'sizeDisplayName', 'plotSize', 'size']);
    if (RegExp(r'^[a-f0-9]{24}$').hasMatch(size)) size = '';
    final dim = RegExp(r'^(.*?)\s*=').firstMatch(size)?.group(1)?.trim();
    return BookingPlot(
      id: bkStr(j, ['id', '_id']),
      projectId: bkStr(j, ['projectId', 'siteId', 'project.id', 'project._id']),
      siteName: bkStr(j, ['siteName', 'projectName', 'site', 'project.name']),
      sectorName: bkStr(j, ['sectorName', 'sector']),
      blockName: bkStr(j, ['blockName', 'block']),
      plotNumber: bkStr(j, ['plotNumber', 'plotNo', 'number']),
      sizeLabel: (dim != null && dim.isNotEmpty) ? dim : size,
      area: area,
      rate: rate,
      plcAmount: plc,
      totalCost: total,
      plcNames: plcNames,
      status: bkStr(j, ['status']),
      raw: Map<String, dynamic>.from(j),
    );
  }
}

/// One EMI installment from GET /bookings/:id/emi-schedule
class EmiInstallment {
  final int installmentNo;
  final String dueDate;
  final double amount;
  final double paidAmount;
  final String status;
  final String paidDate;

  EmiInstallment({
    required this.installmentNo,
    required this.dueDate,
    required this.amount,
    required this.paidAmount,
    required this.status,
    required this.paidDate,
  });

  bool get isPaid {
    final s = status.toLowerCase();
    return s == 'paid' || s == 'completed' || s == 'success' || (amount > 0 && paidAmount >= amount);
  }

  bool get isOverdue => status.toLowerCase().contains('overdue');

  factory EmiInstallment.fromApi(Map j, int index) => EmiInstallment(
    installmentNo: bkNum(j, ['installmentNo', 'installmentNumber', 'emiNo', 'no', 'month']).round() == 0
        ? index + 1
        : bkNum(j, ['installmentNo', 'installmentNumber', 'emiNo', 'no', 'month']).round(),
    dueDate: bkDate(bkStr(j, ['dueDate', 'date', 'emiDate'])),
    amount: bkNum(j, ['amount', 'emiAmount', 'installmentAmount', 'dueAmount']),
    paidAmount: bkNum(j, ['paidAmount', 'amountPaid']),
    status: bkStr(j, ['status']).isEmpty ? 'Due' : bkStr(j, ['status']),
    paidDate: bkDate(bkStr(j, ['paidDate', 'paymentDate'])),
  );
}

/// One record from GET /plots/hold
class PlotHoldRecord {
  final Map<String, dynamic> raw;
  PlotHoldRecord(this.raw);
  String get id => bkStr(raw, ['id', '_id']);
  String get plotNumber => bkStr(raw, ['plotNumber', 'plot.plotNumber']);
  String get siteName => bkStr(raw, ['site', 'siteName', 'projectName', 'plot.siteName']);
  String get sector => bkStr(raw, ['sector', 'sectorName', 'plot.sectorName']);
  String get block => bkStr(raw, ['block', 'blockName', 'plot.blockName']);
  String get customerName => bkStr(raw, ['customerName']);
  String get mobile => bkStr(raw, ['customerMobile', 'mobile']);
  double get tokenAmount => bkNum(raw, ['holdAmount', 'tokenAmount', 'amount']);
  String get holdDate => bkDate(bkStr(raw, ['holdFromDate', 'holdDate', 'fromDate', 'createdAt']));
  String get expiryDate => bkDate(bkStr(raw, ['holdToDate', 'expiryDate', 'toDate']));
  String get remark => bkStr(raw, ['remarks', 'internalRemark', 'remark']);
  String get requestType => bkStr(raw, ['requestType', 'type']);
  String get requestedBy => bkStr(raw, ['associateName', 'requestedByName', 'requestedBy', 'createdByName']);
  String get status => bkStr(raw, ['status']).isEmpty ? 'Hold' : bkStr(raw, ['status']);
  bool get isExpired {
    final e = bkStr(raw, ['expiryDate', 'toDate']);
    final d = DateTime.tryParse(e);
    return d != null && d.isBefore(DateTime.now().subtract(const Duration(days: 1)));
  }
}

/// One record from GET /plots/registries
class PlotRegistryRecord {
  final Map<String, dynamic> raw;
  PlotRegistryRecord(this.raw);
  String get id => bkStr(raw, ['id', '_id']);
  String get registryNo => bkStr(raw, ['registryNo', 'registryNumber']);
  String get deedDate => bkDate(bkStr(raw, ['deedDate', 'registryDate', 'createdAt']));
  String get plotNumber => bkStr(raw, ['plotNumber', 'plot.plotNumber']);
  String get siteName => bkStr(raw, ['siteName', 'site', 'projectName']);
  String get sector => bkStr(raw, ['sectorName', 'sector']);
  String get block => bkStr(raw, ['blockName', 'block']);
  String get customerName => bkStr(raw, ['customerName']);
  String get customerId => bkStr(raw, ['customerCode', 'customerId']);
  String get bookingNo => bkStr(raw, ['bookingNo', 'bookingNumber']);
  String get subRegistrar => bkStr(raw, ['subRegistrar']);
  double get area => bkNum(raw, ['areaSqFt', 'area']);
  String get unit => bkStr(raw, ['unit']).isEmpty ? 'Sq/Ft' : bkStr(raw, ['unit']);
  double get rate => bkNum(raw, ['plotRate', 'rate']);
  double get amount => bkNum(raw, ['netAmount', 'amount', 'basicAmount']);
  double get plc => bkNum(raw, ['totalPlcAmount', 'plc']);
  double get stampDuty => bkNum(raw, ['stampDuty']);
  String get status => bkStr(raw, ['status']).isEmpty ? 'Registered' : bkStr(raw, ['status']);
  String get remarks => bkStr(raw, ['remarks']);
}

/// One record from GET /plots/cancelled
class CancellationRecord {
  final Map<String, dynamic> raw;
  CancellationRecord(this.raw);
  String get bookingNo => bkStr(raw, ['bookingNo', 'bookingNumber', 'booking.bookingNo']);
  String get bookingDate => bkDate(bkStr(raw, ['bookingDate', 'booking.bookingDate']));
  String get cancelDate => bkDate(bkStr(raw, ['cancelDate', 'createdAt']));
  String get plotNumber => bkStr(raw, ['plotNumber', 'booking.plotNumber']);
  String get siteName => bkStr(raw, ['siteName', 'site', 'booking.siteName']);
  String get sector => bkStr(raw, ['sectorName', 'sector', 'booking.sectorName']);
  String get block => bkStr(raw, ['blockName', 'block', 'booking.blockName']);
  String get customerName => bkStr(raw, ['customerName', 'booking.customerName']);
  String get customerId => bkStr(raw, ['customerCode', 'customerId', 'booking.customerCode']);
  String get associateName => bkStr(raw, ['associateName', 'booking.associateName']);
  String get associateId => bkStr(raw, ['associateCode', 'associateId', 'booking.associateCode']);
  double get totalPaid => bkNum(raw, ['totalPaid', 'paidAmount', 'booking.totalPaid']);
  double get deduction => bkNum(raw, ['deductionAmount', 'deduction']);
  double get refundAmount => bkNum(raw, ['refundAmount']);
  String get refundMode => bkStr(raw, ['refundMode']);
  String get refundRefNo => bkStr(raw, ['refundTransactionRef', 'refundRefNo', 'refundChequeNo']);
  String get reason => bkStr(raw, ['cancellationReason', 'reason', 'remark']);
}

/// Site / Sector / Block / Plot No – the "Find Plot" form of the website.
class PlotQuery {
  final String site;
  final String sector;
  final String block;
  final String plotNumber;
  const PlotQuery({this.site = '', this.sector = '', this.block = '', this.plotNumber = ''});
  bool get isEmpty => site.isEmpty && sector.isEmpty && block.isEmpty && plotNumber.isEmpty;
}

/// Search & Filter panel values (website "Search & Filter" cards).
class PlotFilter {
  final String customerId;
  final String associateId;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String bookingNo;
  final String site;
  final String sector;
  final String block;
  final String plotNumber;
  final String plc;
  const PlotFilter({
    this.customerId = '',
    this.associateId = '',
    this.fromDate,
    this.toDate,
    this.bookingNo = '',
    this.site = '',
    this.sector = '',
    this.block = '',
    this.plotNumber = '',
    this.plc = '',
  });

  PlotQuery get query => PlotQuery(site: site, sector: sector, block: block, plotNumber: plotNumber);

  bool get isEmpty =>
      customerId.isEmpty &&
          associateId.isEmpty &&
          fromDate == null &&
          toDate == null &&
          bookingNo.isEmpty &&
          site.isEmpty &&
          sector.isEmpty &&
          block.isEmpty &&
          plotNumber.isEmpty &&
          plc.isEmpty;

  int get count =>
      [
        customerId,
        associateId,
        bookingNo,
        site,
        sector,
        block,
        plotNumber,
        plc,
      ].where((x) => x.isNotEmpty).length +
          (fromDate != null ? 1 : 0) +
          (toDate != null ? 1 : 0);

  static bool _has(String value, String wanted) => wanted.isEmpty || value.toLowerCase().contains(wanted.toLowerCase());
  static bool _same(String value, String wanted) => wanted.isEmpty || value.trim().toLowerCase() == wanted.trim().toLowerCase();

  /// dd/mm/yyyy or yyyy-mm-dd -> DateTime
  static DateTime? parseDate(String s) {
    final t = s.trim();
    final a = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(t);
    if (a != null) return DateTime(int.parse(a[1]!), int.parse(a[2]!), int.parse(a[3]!));
    final b = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(t);
    if (b != null) return DateTime(int.parse(b[3]!), int.parse(b[2]!), int.parse(b[1]!));
    return null;
  }

  /// true when a record matches every filled field
  bool matches({
    String customerId = '',
    String associateId = '',
    String date = '',
    String bookingNo = '',
    String site = '',
    String sector = '',
    String block = '',
    String plotNumber = '',
    String plc = '',
  }) {
    if (!_has(customerId, this.customerId) || !_has(associateId, this.associateId) || !_has(bookingNo, this.bookingNo)) return false;
    if (!_same(site, this.site) || !_same(sector, this.sector) || !_same(block, this.block)) return false;
    if (!_has(plotNumber, this.plotNumber) || !_has(plc, this.plc)) return false;
    if (fromDate != null || toDate != null) {
      final d = parseDate(date);
      if (d == null) return false;
      if (fromDate != null && d.isBefore(DateTime(fromDate!.year, fromDate!.month, fromDate!.day))) return false;
      if (toDate != null && d.isAfter(DateTime(toDate!.year, toDate!.month, toDate!.day, 23, 59))) return false;
    }
    return true;
  }
}
