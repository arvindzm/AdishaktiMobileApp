import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_plot_services/booking_service.dart' as admin;
import '../../common/associate_api.dart';
import '../models/plot_model.dart';

class PlotInventoryService {
  /// Plot inventory – GET /plots/inventory (wahi API jo admin panel use karta hai).
  /// API na chale to demo data.
  static Future<List<PlotModel>> fetchPlotInventory({
    String? site,
    String? sector,
    String? block,
    String? status,
  }) async {
    try {
      final plots = await admin.BookingService.fetchAllPlots(
        status: status,
        siteName: site,
        sector: sector,
        block: block,
      );
      return plots.map((pl) {
        final raw = pl.raw;
        final p = AssociateApi.pick;
        return PlotModel(
          plotId: pl.id,
          plotNo: pl.plotNumber,
          siteName: pl.siteName,
          sector: pl.sectorName,
          block: pl.blockName,
          areaSqFt: pl.area > 0 ? '${pl.area.toStringAsFixed(pl.area % 1 == 0 ? 0 : 1)} Sq.Ft.' : pl.sizeLabel,
          ratePerSqFt: AssociateApi.rupees(pl.rate),
          totalAmount: AssociateApi.rupees(pl.totalCost),
          facing: p(raw, ['facing', 'direction'], '-'),
          status: _status(pl.status),
          customerName: p(raw, ['customerName', 'customer.fullName', 'bookedBy']),
          customerMobile: p(raw, ['customerMobile', 'customer.mobile']),
          bookingDate: AssociateApi.niceDate(p(raw, ['bookingDate', 'bookedAt'])),
        );
      }).toList();
    } catch (e) {
      debugPrint('[ASSOCIATE] plot inventory API failed, showing demo: $e');
      return PlotModel.samplePlots;
    }
  }

  /// Backend status ko screen ke naam me badalta hai (Available / Booked / On Hold / Registered / Cancelled)
  static String _status(String s) {
    final v = s.toLowerCase();
    if (v.contains('avail') || v.isEmpty) return 'Available';
    if (v.contains('hold')) return 'On Hold';
    if (v.contains('regist')) return 'Registered';
    if (v.contains('cancel')) return 'Cancelled';
    if (v.contains('book') || v.contains('sold')) return 'Booked';
    return s;
  }
}
