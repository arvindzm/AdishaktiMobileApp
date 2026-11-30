import 'dart:async';
import '../admin_plot_models/payment_model.dart';

/// Service for managing plot amount payments, EMI schedules, and receipt printing.
class PaymentService {
  static final List<PlotPaymentRecord> _paymentsDatabase = [
    PlotPaymentRecord(id: 'PMT-101', receiptNo: 'RCP-2025-101', bookingNumber: 'BK-2025-101', customerName: 'Rajesh Kumar', plotNumber: 'Plot #102', paymentAmount: 500000, paymentDate: '15/01/2025', paymentMode: 'RTGS/NEFT', bankDetails: 'State Bank of India (Ref #98112233)'),
    PlotPaymentRecord(id: 'PMT-102', receiptNo: 'RCP-2025-102', bookingNumber: 'BK-2025-102', customerName: 'Sunita Sharma', plotNumber: 'Plot #201', paymentAmount: 600000, paymentDate: '20/01/2025', paymentMode: 'Cheque', bankDetails: 'HDFC Bank (Chq #501920)'),
  ];

  static final List<EmiScheduleItem> _emiScheduleDatabase = [
    EmiScheduleItem(installmentNo: 1, dueDate: '15/02/2025', emiAmount: 87500, interestAmount: 8750, principalAmount: 78750, status: 'Paid'),
    EmiScheduleItem(installmentNo: 2, dueDate: '15/03/2025', emiAmount: 87500, interestAmount: 8000, principalAmount: 79500, status: 'Due'),
    EmiScheduleItem(installmentNo: 3, dueDate: '15/04/2025', emiAmount: 87500, interestAmount: 7250, principalAmount: 80250, status: 'Due'),
  ];

  static Future<bool> submitPayment(PlotPaymentRecord payment) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _paymentsDatabase.insert(0, payment);
    return true;
  }

  static Future<List<EmiScheduleItem>> fetchEmiSchedule(String bookingNo) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _emiScheduleDatabase;
  }

  static Future<List<PlotPaymentRecord>> fetchReceipts({String? query}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _paymentsDatabase;
  }
}
