library;

/// Plot and Site Master Models for Adi Shakti Plot Module.

class PlotItem {
  final String id;
  final String plotNumber; // e.g. Plot #102
  String siteName;
  String sectorName;
  String blockName;
  double widthFt;
  double heightFt;
  double areaSqFt;
  double ratePerSqFt;
  double plcCharge;
  double developmentCharge;
  String status; // 'Available', 'Booked', 'On Hold', 'Cancelled', 'Registered'

  PlotItem({
    required this.id,
    required this.plotNumber,
    required this.siteName,
    required this.sectorName,
    required this.blockName,
    required this.widthFt,
    required this.heightFt,
    required this.areaSqFt,
    required this.ratePerSqFt,
    this.plcCharge = 0.0,
    this.developmentCharge = 0.0,
    this.status = 'Available',
  });

  double get baseAmount => areaSqFt * ratePerSqFt;
  double get netPlotAmount => baseAmount + plcCharge + developmentCharge;

  factory PlotItem.fromJson(Map<String, dynamic> json) {
    return PlotItem(
      id: json['id'] as String? ?? '',
      plotNumber: json['plotNumber'] as String? ?? '',
      siteName: json['siteName'] as String? ?? '',
      sectorName: json['sectorName'] as String? ?? '',
      blockName: json['blockName'] as String? ?? '',
      widthFt: (json['widthFt'] as num?)?.toDouble() ?? 0.0,
      heightFt: (json['heightFt'] as num?)?.toDouble() ?? 0.0,
      areaSqFt: (json['areaSqFt'] as num?)?.toDouble() ?? 0.0,
      ratePerSqFt: (json['ratePerSqFt'] as num?)?.toDouble() ?? 0.0,
      plcCharge: (json['plcCharge'] as num?)?.toDouble() ?? 0.0,
      developmentCharge: (json['developmentCharge'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'Available',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'plotNumber': plotNumber,
        'siteName': siteName,
        'sectorName': sectorName,
        'blockName': blockName,
        'widthFt': widthFt,
        'heightFt': heightFt,
        'areaSqFt': areaSqFt,
        'ratePerSqFt': ratePerSqFt,
        'plcCharge': plcCharge,
        'developmentCharge': developmentCharge,
        'status': status,
      };
}
