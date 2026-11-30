library;

/// Payment, EMI Schedule, and Receipt Models for Adi Shakti Plot Module.

class PlotPaymentRecord {
  final String id;
  final String receiptNo; // e.g. RCP-2025-101
  final String bookingNumber;
  final String customerName;
  final String plotNumber;
  final double paymentAmount;
  final String paymentDate;
  final String paymentMode;
  final String bankDetails;
  final String status;

  PlotPaymentRecord({
    required this.id,
    required this.receiptNo,
    required this.bookingNumber,
    required this.customerName,
    required this.plotNumber,
    required this.paymentAmount,
    required this.paymentDate,
    required this.paymentMode,
    required this.bankDetails,
    this.status = 'Paid',
  });
}

class EmiScheduleItem {
  final int installmentNo;
  final String dueDate;
  final double emiAmount;
  final double interestAmount;
  final double principalAmount;
  String status; // 'Paid', 'Due', 'Overdue'

  EmiScheduleItem({
    required this.installmentNo,
    required this.dueDate,
    required this.emiAmount,
    required this.interestAmount,
    required this.principalAmount,
    this.status = 'Due',
  });
}
