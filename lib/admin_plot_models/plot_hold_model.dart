library;

/// Plot Hold Model for Adi Shakti Plot Module.

class PlotHoldRecord {
  final String id;
  final String holdId; // e.g. HLD-2025-101
  final String siteName;
  final String sectorName;
  final String blockName;
  final String plotNumber;
  final double holdAmount;
  final String holdFromDate;
  final String holdToDate;
  final String customerName;
  final String mobileNumber;
  final String remark;
  String status; // 'Active Hold', 'Released', 'Expired'

  PlotHoldRecord({
    required this.id,
    required this.holdId,
    required this.siteName,
    required this.sectorName,
    required this.blockName,
    required this.plotNumber,
    required this.holdAmount,
    required this.holdFromDate,
    required this.holdToDate,
    required this.customerName,
    required this.mobileNumber,
    required this.remark,
    this.status = 'Active Hold',
  });
}
