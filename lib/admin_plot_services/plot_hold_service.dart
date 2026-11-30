import 'dart:async';
import '../admin_plot_models/plot_hold_model.dart';

/// Service for managing plot hold requests and active hold directory.
class PlotHoldService {
  static final List<PlotHoldRecord> _holdsDatabase = [
    PlotHoldRecord(
      id: 'HLD-101',
      holdId: 'HLD-2025-101',
      siteName: 'Green Valley Enclave',
      sectorName: 'Sector A',
      blockName: 'Block 1',
      plotNumber: 'Plot #103',
      holdAmount: 25000,
      holdFromDate: '01/02/2025',
      holdToDate: '15/02/2025',
      customerName: 'Anil Sharma',
      mobileNumber: '9811223344',
      remark: 'Customer requested 2 weeks hold for bank loan sanction.',
      status: 'Active Hold',
    ),
  ];

  static Future<bool> createHold(PlotHoldRecord hold) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _holdsDatabase.insert(0, hold);
    return true;
  }

  static Future<List<PlotHoldRecord>> fetchHoldList({String? site, String? plotNo}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _holdsDatabase;
  }
}
