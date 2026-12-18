import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_plot_services/booking_service.dart' as admin;
import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../../team/services/associate_team_service.dart';
import '../models/booking_model.dart';

class BookingService {
  /// Associate ki bookings.
  /// 1) Associate wali API  2) Admin /bookings me se meri + meri downline ki bookings.
  /// Kuch na mile to khali list (koi demo data nahi).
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
      // Some answers split self and team: {data: {selfBookings: [..], teamBookings: [..]}}
      final o = AssociateApi.objectOf(data);
      List<Map<String, dynamic>> part(List<String> keys) {
        for (final k in keys) {
          if (o[k] is List) return AssociateApi.listOf(o[k]);
        }
        return const [];
      }
      final selfRows = part(['selfBookings', 'self', 'myBookings', 'own']);
      final teamRows = part(['teamBookings', 'team', 'downlineBookings']);
      if (selfRows.isNotEmpty || teamRows.isNotEmpty) {
        return [
          for (final j in selfRows) fromApi({...j, 'isSelf': true}, me),
          for (final j in teamRows) fromApi({...j, 'isSelf': false}, me),
        ];
      }
      return AssociateApi.listOf(data).map((j) => fromApi(j, me)).toList();
    } catch (e) {
      debugPrint('[ASSOCIATE] ${AssociateEndpoints.bookings} failed, using /bookings fallback: $e');
    }

    // 2) Admin bookings list -> my own bookings (self) + my downline's bookings (team)
    try {
      final all = await admin.BookingService.getBookings();
      final team = <String>{};
      try {
        for (final m in await AssociateTeamService.fetchDownline()) {
          if (m.associateId.trim().isNotEmpty) team.add(m.associateId.trim().toUpperCase());
        }
      } catch (_) {}
      bool inRange(String date, String created) {
        if (fromDate == null && toDate == null) return true;
        final d = DateTime.tryParse(date) ?? DateTime.tryParse(created);
        if (d == null) return true;
        if (fromDate != null && d.isBefore(DateTime(fromDate.year, fromDate.month, fromDate.day))) return false;
        if (toDate != null && d.isAfter(DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59))) return false;
        return true;
      }
      final out = <BookingModel>[];
      for (final r in all) {
        final a = r.associateId.trim().toUpperCase();
        if (a.isEmpty || (a != me && !team.contains(a))) continue;
        if (!inRange(r.bookingDate, r.raw['createdAt']?.toString() ?? '')) continue;
        out.add(fromApi(r.raw, me));
      }
      return out;
    } catch (e) {
      debugPrint('[ASSOCIATE] /bookings fallback failed: $e');
    }

    return const [];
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
