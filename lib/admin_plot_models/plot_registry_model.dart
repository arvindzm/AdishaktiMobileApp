library;

/// Data models for Plot Registry & Registry List in Adi Shakti.

class PlotRegistryRecord {
  final String id;
  final String registryId; // e.g. REG-2025-101
  final String plotNumber; // e.g. Plot #102
  String customerName;
  String customerId;
  String projectName;
  String sectorBlock;
  String registryDate;
  double registryAmount;
  double stampDutyAmount;
  String registryOffice;
  String status; // 'Completed', 'In Progress', 'Pending'

  PlotRegistryRecord({
    required this.id,
    required this.registryId,
    required this.plotNumber,
    required this.customerName,
    required this.customerId,
    required this.projectName,
    required this.sectorBlock,
    required this.registryDate,
    required this.registryAmount,
    required this.stampDutyAmount,
    required this.registryOffice,
    this.status = 'Completed',
  });

  factory PlotRegistryRecord.fromJson(Map<String, dynamic> json) {
    return PlotRegistryRecord(
      id: json['id'] as String? ?? '',
      registryId: json['registryId'] as String? ?? '',
      plotNumber: json['plotNumber'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      projectName: json['projectName'] as String? ?? '',
      sectorBlock: json['sectorBlock'] as String? ?? '',
      registryDate: json['registryDate'] as String? ?? '',
      registryAmount: (json['registryAmount'] as num?)?.toDouble() ?? 0.0,
      stampDutyAmount: (json['stampDutyAmount'] as num?)?.toDouble() ?? 0.0,
      registryOffice: json['registryOffice'] as String? ?? '',
      status: json['status'] as String? ?? 'Completed',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'registryId': registryId,
        'plotNumber': plotNumber,
        'customerName': customerName,
        'customerId': customerId,
        'projectName': projectName,
        'sectorBlock': sectorBlock,
        'registryDate': registryDate,
        'registryAmount': registryAmount,
        'stampDutyAmount': stampDutyAmount,
        'registryOffice': registryOffice,
        'status': status,
      };
}
