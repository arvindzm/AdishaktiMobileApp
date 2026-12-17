import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_plot_services/booking_service.dart' as admin;
import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/booking_model.dart';

class BookingService {
  /// Associate ki bookings.
  /// 1) Associate wali API  2) Admin /bookings me se sirf meri bookings  3) Demo data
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
    final me = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();

    // 1) Associate API
    try {
      final data = await AssociateApi.get(AssociateEndpoints.bookings, query: {
        'customerId': customerId,
        'bookingNo': bookingNo,
        'site': site,
        'sector': sector,
        'block': block,
        'plotNo': plotNo,
        'fromDate': fromDate,
        'toDate': toDate,
      });
      return AssociateApi.listOf(data).map((j) => fromApi(j, me)).toList();
    } catch (e) {
      debugPrint('[ASSOCIATE] bookings API not ready: $e');
    }

    // 2) Admin bookings list, filtered to my own bookings
    try {
      final all = await admin.BookingService.getBookings();
      return all
          .where((b) => b.associateId.trim().toUpperCase() == me)
          .map((b) => fromApi(b.raw, me))
          .toList();
    } catch (e) {
      debugPrint('[ASSOCIATE] /bookings fallback failed: $e');
    }

    // 3) Demo data
    return BookingModel.sampleBookings;
  }

  /// API JSON -> BookingModel (bahut saare field naam samajhta hai)
  static BookingModel fromApi(Map<String, dynamic> j, String me) {
    final p = AssociateApi.pick;
    final assoc = p(j, ['associateCode', 'associateId', 'associate.loginId', 'associate.associateId']);
    final selfFlag = j['isSelf'];
    final isSelf = selfFlag is bool ? selfFlag : (assoc.isEmpty || assoc.trim().toUpperCase() == me);
    return BookingModel(
      bookingNo: p(j, ['bookingNumber', 'bookingNo', 'bookingCode', 'bookingId', 'id']),
      customerName: p(j, ['customerName', 'customer.fullName', 'customer.name']),
      customerId: p(j, ['customerCode', 'customerId', 'customer.customerCode', 'customer.customerId']),
      customerMobile: p(j, ['customerMobile', 'mobile', 'customer.mobile']),
      siteName: p(j, ['siteName', 'projectName', 'site', 'plot.siteName']),
      sector: p(j, ['sectorName', 'sector', 'plot.sectorName']),
      block: p(j, ['blockName', 'block', 'plot.blockName']),
      plotNo: p(j, ['plotNumber', 'plotNo', 'plot.plotNumber']),
      plotAreaSqFt: p(j, ['plotSizeLabel', 'plotSize', 'plotAreaSqFt', 'areaSqFt', 'area']),
      totalAmount: AssociateApi.rupees(p(j, ['netAmount', 'totalAmount', 'totalCost', 'plotAmount'], '0')),
      paidAmount: AssociateApi.rupees(p(j, ['paidAmount', 'totalPaid', 'bookingAmount'], '0')),
      commissionEarned: AssociateApi.rupees(p(j, ['commissionEarned', 'commission', 'commissionAmount'], '0')),
      bookingDate: AssociateApi.niceDate(p(j, ['bookingDate', 'date', 'createdAt'])),
      status: p(j, ['status', 'bookingStatus'], 'Active'),
      isSelf: isSelf,
      associateId: assoc,
      associateName: p(j, ['associateName', 'associate.fullName', 'associate.name']),
    );
  }
}
