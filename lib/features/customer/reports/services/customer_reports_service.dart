import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_plot_models/booking_model.dart';
import '../../../../admin_plot_services/booking_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../associate/common/associate_api.dart';
import '../models/customer_reports_model.dart';

/// ============================================================
///  CUSTOMER PANEL – API LINKS (sirf yahan path badlo)
/// ============================================================
class CustomerEndpoints {
  static const myBookings = ''; // was '/customers/my-bookings' // not on backend (404, checked 17 Dec) -> uses /bookings
}

class CustomerReportsService {
  /// Last call me server se data nahi aaya? (screen pe message dikhane ke liye)
  static bool lastBookingsFailed = false;
  static bool lastPlotsFailed = false;

  /// Bina filter ki poori list (dropdown options banane ke liye)
  static List<CustomerBookingDetailRecord> lastAllBookings = [];
  static List<CustomerPlotRecord> lastAllPlots = [];

  /// Customer ki bookings ka raw record (EMI schedule, associate info ke liye)
  static List<BookingApiRecord> lastRawBookings = [];

  /// "dd/mm/yyyy" ya "yyyy-mm-dd" -> DateTime
  static DateTime? parseDate(String s) {
    final t = s.trim();
    var m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(t);
    if (m != null) return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
    m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(t);
    if (m != null) return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    return DateTime.tryParse(t);
  }

  /// Customer ki bookings (sirf logged-in customer ki, koi dummy data nahi).
  /// 1) Customer wali API  2) /bookings me se sirf meri bookings
  static Future<List<CustomerBookingDetailRecord>> fetchBookingDetails({
    String? site,
    String? sector,
    String? block,
    String? plotNo,
    String? associateId,
    String? customerId,
    String? bookingNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final me = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    List<CustomerBookingDetailRecord>? list;
    lastBookingsFailed = false;
    lastRawBookings = [];

    bool mine(BookingApiRecord b) {
      final c = b.customerId.trim().toUpperCase();
      return c.isEmpty || c == me;
    }

    // 1) Customer API
    try {
      final rows = AssociateApi.listOf(await AssociateApi.get(CustomerEndpoints.myBookings));
      final recs = rows.map(BookingApiRecord.fromApi).where(mine).toList();
      lastRawBookings = recs;
      list = [for (var i = 0; i < recs.length; i++) _fromRecord(recs[i], i + 1)];
    } catch (e) {
      debugPrint('[CUSTOMER] my-bookings API not ready: $e');
    }

    // 2) /bookings me se sirf is customer ki
    if (list == null || list.isEmpty) {
      try {
        final all = await BookingService.getBookings();
        final recs = all.where((b) => b.customerId.trim().toUpperCase() == me && me.isNotEmpty).toList();
        lastRawBookings = recs;
        list = [for (var i = 0; i < recs.length; i++) _fromRecord(recs[i], i + 1)];
      } catch (e) {
        debugPrint('[CUSTOMER] /bookings fallback failed: $e');
      }
    }

    if (list == null) {
      lastBookingsFailed = true;
      list = [];
    }
    lastAllBookings = list;

    bool has(String? f) => f != null && f.trim().isNotEmpty && !f.startsWith('All ');
    bool like(String v, String? f) => !has(f) || v.toLowerCase().contains(f!.trim().toLowerCase());
    final from = fromDate == null ? null : DateTime(fromDate.year, fromDate.month, fromDate.day);
    final to = toDate == null ? null : DateTime(toDate.year, toDate.month, toDate.day);
    return list.where((b) {
      if (from != null || to != null) {
        final d = parseDate(b.bookingDate);
        if (d == null) return false;
        if (from != null && d.isBefore(from)) return false;
        if (to != null && d.isAfter(to)) return false;
      }
      return like(b.siteName, site) &&
          like(b.sector, sector) &&
          like(b.block, block) &&
          like(b.plotInfo, plotNo) &&
          like(b.associateId, associateId) &&
          like(b.customerId, customerId) &&
          like(b.bookingNo, bookingNo);
    }).toList();
  }

  static CustomerBookingDetailRecord _fromRecord(BookingApiRecord b, int sr) {
    final emi = b.emiMonths > 0 ? '${b.emiMonths} x ${AssociateApi.rupees(b.emiAmount)}' : '-';
    return CustomerBookingDetailRecord(
      srNo: sr,
      customerName: b.customerName,
      customerId: b.customerId,
      associateName: b.associateName,
      associateId: b.associateId,
      plotInfo: [b.plotNumber, b.plotSize].where((x) => x.isNotEmpty).join(' • '),
      siteName: b.siteName,
      sector: b.sectorName,
      block: b.blockName,
      bookingNo: b.bookingNumber,
      bookingAmount: AssociateApi.rupees(b.totalAmount),
      paidAmount: AssociateApi.rupees(b.paidAmount),
      plan: b.paymentPlan.isEmpty ? '-' : b.paymentPlan,
      totalEmi: emi,
      dueAmount: AssociateApi.rupees(b.balanceAmount),
      status: b.status,
      bookingDate: b.bookingDate,
    );
  }

  /// Plot availability – GET /plots/inventory (live). API na chale to khali list.
  static Future<List<CustomerPlotRecord>> fetchPlotAvailability({
    String? site,
    String? sector,
    String? block,
    String? plotNo,
    String? status,
  }) async {
    List<CustomerPlotRecord> list;
    lastPlotsFailed = false;
    try {
      final plots = await BookingService.fetchAllPlots();
      list = plots.map((pl) {
        return CustomerPlotRecord(
          plotNo: pl.plotNumber,
          siteName: pl.siteName,
          sector: pl.sectorName,
          block: pl.blockName,
          areaSqFt: pl.area > 0 ? '${pl.area.toStringAsFixed(pl.area % 1 == 0 ? 0 : 1)} Sq.Ft.' : pl.sizeLabel,
          ratePerSqFt: AssociateApi.rupees(pl.rate),
          totalAmount: AssociateApi.rupees(pl.totalCost),
          facing: AssociateApi.pick(pl.raw, ['facing', 'direction'], '-'),
          status: _status(pl.status),
        );
      }).toList();
    } catch (e) {
      debugPrint('[CUSTOMER] plot inventory failed: $e');
      lastPlotsFailed = true;
      list = [];
    }
    lastAllPlots = list;

    bool has(String? f) => f != null && f.trim().isNotEmpty && !f.startsWith('All');
    bool like(String v, String? f) => !has(f) || v.toLowerCase().contains(f!.trim().toLowerCase());
    return list.where((p) {
      final matchesStatus = !has(status) || p.status.toLowerCase() == status!.toLowerCase();
      return like(p.siteName, site) && like(p.sector, sector) && like(p.block, block) && like(p.plotNo, plotNo) && matchesStatus;
    }).toList();
  }

  /// Backend status -> screen ka naam (Available / On Hold / Booked / Allotted)
  static String _status(String s) {
    final v = s.toLowerCase();
    if (v.contains('avail') || v.isEmpty) return 'Available';
    if (v.contains('hold')) return 'On Hold';
    if (v.contains('regist') || v.contains('allot')) return 'Allotted';
    if (v.contains('book') || v.contains('sold')) return 'Booked';
    return s;
  }
}
