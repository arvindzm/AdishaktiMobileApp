import 'dart:async';
import '../admin_plot_models/booking_model.dart';

/// Service for managing plot bookings and booking list queries.
class BookingService {
  static final List<PlotBookingRecord> _bookingsDatabase = [
    PlotBookingRecord(
      id: 'BK-101',
      bookingNumber: 'BK-2025-101',
      customerId: 'CUST-1001',
      customerName: 'Rajesh Kumar',
      associateId: 'AS-10201',
      associateName: 'Albert Yoga',
      siteName: 'Green Valley Enclave',
      sectorName: 'Sector A',
      blockName: 'Block 1',
      plotNumber: 'Plot #102',
      plotRate: 1250,
      plotArea: 1200,
      netPlotAmount: 1575000,
      discountAmount: 25000,
      bookingAmount: 500000,
      bookingDate: '15/01/2025',
      paymentMode: 'RTGS/NEFT',
      paymentPlan: 'EMI Plan',
      numberOfEmis: 12,
      status: 'Active',
    ),
    PlotBookingRecord(
      id: 'BK-102',
      bookingNumber: 'BK-2025-102',
      customerId: 'CUST-1002',
      customerName: 'Sunita Sharma',
      associateId: 'AS-10001',
      associateName: 'Adi Shakti Head Office',
      siteName: 'Sunrise City Colony',
      sectorName: 'Phase 1',
      blockName: 'Block 1',
      plotNumber: 'Plot #201',
      plotRate: 1100,
      plotArea: 2000,
      netPlotAmount: 2275000,
      discountAmount: 50000,
      bookingAmount: 600000,
      bookingDate: '20/01/2025',
      paymentMode: 'Cheque',
      paymentPlan: 'Full Payment',
      numberOfEmis: 1,
      status: 'Active',
    ),
  ];

  static Future<bool> createBooking(PlotBookingRecord booking) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _bookingsDatabase.insert(0, booking);
    return true;
  }

  static Future<List<PlotBookingRecord>> fetchBookingList({String? bookingNo, String? customerId, String? associateId}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _bookingsDatabase.where((b) {
      if (bookingNo != null && bookingNo.isNotEmpty && !b.bookingNumber.toLowerCase().contains(bookingNo.toLowerCase())) return false;
      if (customerId != null && customerId.isNotEmpty && !b.customerId.toLowerCase().contains(customerId.toLowerCase())) return false;
      return true;
    }).toList();
  }
}
