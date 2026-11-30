library;

/// Plot Cancellation Record Model for Adi Shakti Plot Module.

class PlotCancellationRecord {
  final String id;
  final String cancellationId; // e.g. CAN-2025-101
  final String bookingNumber;
  final String customerName;
  final String associateName;
  final String plotNumber;
  final String siteName;
  final String bookingDate;
  final String cancellationDate;
  final double bookingAmount;
  final double refundAmount;
  final String reason;
  final String status;

  PlotCancellationRecord({
    required this.id,
    required this.cancellationId,
    required this.bookingNumber,
    required this.customerName,
    required this.associateName,
    required this.plotNumber,
    required this.siteName,
    required this.bookingDate,
    required this.cancellationDate,
    required this.bookingAmount,
    required this.refundAmount,
    required this.reason,
    this.status = 'Cancelled & Refunded',
  });
}
