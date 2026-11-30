import 'dart:async';
import '../admin_plot_models/plot_registry_model.dart';

/// Service for managing plot registry processing and registered plots directory.
class PlotRegistryService {
  static final List<PlotRegistryRecord> _registryDatabase = [
    PlotRegistryRecord(
      id: 'REG-101',
      registryId: 'REG-2025-101',
      plotNumber: 'Plot #102',
      customerName: 'Rajesh Kumar',
      customerId: 'CUST-1001',
      projectName: 'Green Valley Enclave',
      sectorBlock: 'Sector A, Block 1',
      registryDate: '15/01/2025',
      registryAmount: 1500000,
      stampDutyAmount: 105000,
      registryOffice: 'Sub-Registrar Office, District HQ',
      status: 'Completed',
    ),
    PlotRegistryRecord(
      id: 'REG-102',
      registryId: 'REG-2025-102',
      plotNumber: 'Plot #204',
      customerName: 'Sunita Sharma',
      customerId: 'CUST-1002',
      projectName: 'Sunrise City Colony',
      sectorBlock: 'Phase 1, Block B',
      registryDate: '22/01/2025',
      registryAmount: 1800000,
      stampDutyAmount: 126000,
      registryOffice: 'Sub-Registrar Office, District HQ',
      status: 'In Progress',
    ),
  ];

  static Future<bool> registerPlot(PlotRegistryRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _registryDatabase.insert(0, record);
    return true;
  }

  static Future<List<PlotRegistryRecord>> fetchRegistryList({String? query, String? status}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _registryDatabase;
  }
}
