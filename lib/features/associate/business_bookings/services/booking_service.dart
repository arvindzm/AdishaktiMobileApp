import '../models/booking_model.dart';

class BookingService {
  /// Prepared for future API integration: fetches booking list with filters.
  static Future<List<BookingModel>> fetchBookings({
    String? customerId,
    String? bookingNo,
    String? site,
    String? sector,
    String? block,
    String? plotNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    // Returns local demo dataset prepared for future API calls
    return BookingModel.sampleBookings;
  }
}
