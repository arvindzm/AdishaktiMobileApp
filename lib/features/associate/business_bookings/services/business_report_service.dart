import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/booking_model.dart';
import '../models/business_report_model.dart';
import '../../profile/services/associate_profile_service.dart';
import 'booking_service.dart';

class BusinessReportService {
  /// Self + Team business report.
  /// 1) Associate report API  2) Bookings se khud calculate (koi demo data nahi)
  static Future<BusinessReportModel> fetchBusinessReport({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final me = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    final myName = ((await SessionStorage.getUserName()) ?? '').trim();

    // 1) Report API
    try {
      final j = AssociateApi.objectOf(await AssociateApi.get(AssociateEndpoints.businessReport,
          query: {'fromDate': fromDate, 'toDate': toDate}));
      if (j.isNotEmpty) {
        List<BookingModel> list(String k) =>
            AssociateApi.listOf(j[k]).map((b) => BookingService.fromApi(b, me)).toList();
        final self = list('selfBookings');
        final team = list('teamBookings');
        final p = AssociateApi.pick;
        return BusinessReportModel(
          associateId: p(j, ['associateId', 'loginId'], me),
          associateName: p(j, ['associateName', 'name'], myName),
          rankDesignation: p(j, ['rankDesignation', 'designation', 'rank'], 'Associate'),
          selfBusinessAmount: AssociateApi.rupees(p(j, ['selfBusinessAmount', 'selfBusiness'], '0')),
          selfBookingCount: int.tryParse(p(j, ['selfBookingCount'], '${self.length}')) ?? self.length,
          teamBusinessAmount: AssociateApi.rupees(p(j, ['teamBusinessAmount', 'teamBusiness'], '0')),
          teamBookingCount: int.tryParse(p(j, ['teamBookingCount'], '${team.length}')) ?? team.length,
          totalCombinedBusiness: AssociateApi.rupees(p(j, ['totalCombinedBusiness', 'totalBusiness'], '0')),
          totalBookingCount: int.tryParse(p(j, ['totalBookingCount'], '${self.length + team.length}')) ??
              self.length + team.length,
          selfBookings: self,
          teamBookings: team,
        );
      }
    } catch (e) {
      debugPrint('[ASSOCIATE] business report API not ready: $e');
    }

    // 2) Bookings se calculate (agar bookings real API se aayi hain)
    final bookings = await BookingService.fetchBookings(fromDate: fromDate, toDate: toDate);
    var rank = 'Associate';
    try {
      final pr = await AssociateProfileService.fetchProfile();
      if (pr.designation.trim().isNotEmpty) rank = pr.designation.trim();
    } catch (_) {}

    double amt(BookingModel b) => double.tryParse(b.totalAmount.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    bool live(BookingModel b) => !b.status.toLowerCase().contains('cancel') && !b.status.toLowerCase().contains('reject');
    final self = bookings.where((b) => b.isSelf && live(b)).toList();
    final team = bookings.where((b) => !b.isSelf && live(b)).toList();
    final selfAmt = self.fold<double>(0, (s, b) => s + amt(b));
    final teamAmt = team.fold<double>(0, (s, b) => s + amt(b));
    return BusinessReportModel(
      associateId: me,
      associateName: myName.isEmpty ? me : myName,
      rankDesignation: rank,
      selfBusinessAmount: AssociateApi.rupees(selfAmt),
      selfBookingCount: self.length,
      teamBusinessAmount: AssociateApi.rupees(teamAmt),
      teamBookingCount: team.length,
      totalCombinedBusiness: AssociateApi.rupees(selfAmt + teamAmt),
      totalBookingCount: self.length + team.length,
      selfBookings: self,
      teamBookings: team,
    );
  }
}
