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
