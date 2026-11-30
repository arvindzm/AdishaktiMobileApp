import 'dart:async';
import '../admin_plot_models/plot_cancellation_model.dart';

/// Service for managing plot cancellation requests and cancelled bookings list.
class PlotCancellationService {
  static final List<PlotCancellationRecord> _cancellationsDatabase = [
    PlotCancellationRecord(
      id: 'CAN-101',
      cancellationId: 'CAN-2025-101',
      bookingNumber: 'BK-2024-089',
      customerName: 'Priya Patel',
      associateName: 'Dicky Carlo',
      plotNumber: 'Plot #408',
      siteName: 'Green Valley Enclave',
      bookingDate: '10/11/2024',
      cancellationDate: '28/01/2025',
      bookingAmount: 500000,
      refundAmount: 450000,
      reason: 'Personal financial emergency request.',
      status: 'Cancelled & Refunded',
    ),
  ];

  static Future<bool> cancelPlot(PlotCancellationRecord cancellation) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _cancellationsDatabase.insert(0, cancellation);
    return true;
  }

  static Future<List<PlotCancellationRecord>> fetchCancellationList({String? query}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _cancellationsDatabase;
  }
}
