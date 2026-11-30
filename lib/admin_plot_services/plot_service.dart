import 'dart:async';
import '../admin_plot_models/plot_model.dart';

/// Service for managing plot site, sector, block, and plot status inventory.
class PlotService {
  static final List<String> _sites = ['Green Valley Enclave', 'Sunrise City Colony', 'Adi Shakti Residency'];
  static final Map<String, List<String>> _sectors = {
    'Green Valley Enclave': ['Sector A', 'Sector B'],
    'Sunrise City Colony': ['Phase 1', 'Phase 2'],
    'Adi Shakti Residency': ['Block A', 'Block B'],
  };
  static final Map<String, List<String>> _blocks = {
    'Sector A': ['Block 1', 'Block 2'],
    'Sector B': ['Block 3', 'Block 4'],
    'Phase 1': ['Block 1', 'Block 2'],
    'Phase 2': ['Block 3', 'Block 4'],
  };

  static final List<PlotItem> _plotsDatabase = [
    PlotItem(id: 'PLT-101', plotNumber: 'Plot #101', siteName: 'Green Valley Enclave', sectorName: 'Sector A', blockName: 'Block 1', widthFt: 30, heightFt: 40, areaSqFt: 1200, ratePerSqFt: 1250, plcCharge: 50000, developmentCharge: 25000, status: 'Available'),
    PlotItem(id: 'PLT-102', plotNumber: 'Plot #102', siteName: 'Green Valley Enclave', sectorName: 'Sector A', blockName: 'Block 1', widthFt: 30, heightFt: 40, areaSqFt: 1200, ratePerSqFt: 1250, plcCharge: 50000, developmentCharge: 25000, status: 'Booked'),
    PlotItem(id: 'PLT-103', plotNumber: 'Plot #103', siteName: 'Green Valley Enclave', sectorName: 'Sector A', blockName: 'Block 1', widthFt: 30, heightFt: 50, areaSqFt: 1500, ratePerSqFt: 1200, plcCharge: 30000, developmentCharge: 30000, status: 'On Hold'),
    PlotItem(id: 'PLT-201', plotNumber: 'Plot #201', siteName: 'Sunrise City Colony', sectorName: 'Phase 1', blockName: 'Block 1', widthFt: 40, heightFt: 50, areaSqFt: 2000, ratePerSqFt: 1100, plcCharge: 40000, developmentCharge: 35000, status: 'Available'),
  ];

  static Future<List<String>> fetchSites() async => _sites;
  static Future<List<String>> fetchSectors(String site) async => _sectors[site] ?? ['Sector A'];
  static Future<List<String>> fetchBlocks(String sector) async => _blocks[sector] ?? ['Block 1'];

  static Future<List<PlotItem>> fetchPlotStatusList({String? site, String? sector, String? block, String? query}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _plotsDatabase.where((p) {
      if (site != null && site.isNotEmpty && site != 'All' && p.siteName != site) return false;
      if (query != null && query.isNotEmpty && !p.plotNumber.toLowerCase().contains(query.toLowerCase())) return false;
      return true;
    }).toList();
  }

  static Future<PlotItem?> fetchPlotDetails(String site, String sector, String block, String plotNumber) async {
    await Future.delayed(const Duration(milliseconds: 250));
    try {
      return _plotsDatabase.firstWhere((p) => p.plotNumber.toLowerCase() == plotNumber.toLowerCase());
    } catch (_) {
      return _plotsDatabase.first;
    }
  }
}
