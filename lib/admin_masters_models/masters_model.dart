library;

/// Master Data Models for Adi Shakti Admin Panel with JSON serialization.

class ProjectMaster {
  final String id;
  String name;
  String address;

  ProjectMaster({
    required this.id,
    required this.name,
    required this.address,
  });

  factory ProjectMaster.fromJson(Map<String, dynamic> json) {
    return ProjectMaster(
      id: (json['_id'] ?? json['id'])?.toString() ?? '',
      name: (json['name'] ?? json['projectName'] ?? json['siteName'] ?? json['companyName'] ?? '').toString(),
      address: (json['address'] ?? json['location'] ?? json['siteAddress'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
      };
}

class SectorMaster {
  final String id;
  String projectId;
  String projectName;
  String name;

  SectorMaster({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.name,
  });

  factory SectorMaster.fromJson(Map<String, dynamic> json) {
    return SectorMaster(
      id: json['id'] as String? ?? '',
      projectId: json['projectId'] as String? ?? '',
      projectName: json['projectName'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'projectName': projectName,
        'name': name,
      };
}

class BlockMaster {
  final String id;
  String projectId;
  String projectName;
  String sectorId;
  String sectorName;
  String name;

  BlockMaster({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.sectorId,
    required this.sectorName,
    required this.name,
  });

  factory BlockMaster.fromJson(Map<String, dynamic> json) {
    return BlockMaster(
      id: json['id'] as String? ?? '',
      projectId: json['projectId'] as String? ?? '',
      projectName: json['projectName'] as String? ?? '',
      sectorId: json['sectorId'] as String? ?? '',
      sectorName: json['sectorName'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'projectName': projectName,
        'sectorId': sectorId,
        'sectorName': sectorName,
        'name': name,
      };
}

class PlotSizeMaster {
  final String id;
  double widthFt;
  double heightFt;
  double areaSqFt;

  PlotSizeMaster({
    required this.id,
    required this.widthFt,
    required this.heightFt,
    required this.areaSqFt,
  });

  String get displayName =>
      '${widthFt.toStringAsFixed(0)} x ${heightFt.toStringAsFixed(0)} (${areaSqFt.toStringAsFixed(0)} Sq.ft.)';

  factory PlotSizeMaster.fromJson(Map<String, dynamic> json) {
    return PlotSizeMaster(
      id: json['id'] as String? ?? '',
      widthFt: (json['widthFt'] as num?)?.toDouble() ?? 0.0,
      heightFt: (json['heightFt'] as num?)?.toDouble() ?? 0.0,
      areaSqFt: (json['areaSqFt'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'widthFt': widthFt,
        'heightFt': heightFt,
        'areaSqFt': areaSqFt,
      };
}

class PlcMaster {
  final String id;
  String name;
  double chargePercent;

  PlcMaster({
    required this.id,
    required this.name,
    required this.chargePercent,
  });

  factory PlcMaster.fromJson(Map<String, dynamic> json) {
    return PlcMaster(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      chargePercent: (json['chargePercent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'chargePercent': chargePercent,
      };
}

class PlotMasterItem {
  final String id;
  String projectName;
  String sectorName;
  String blockName;
  String sizeDisplayName;
  String plcName;
  String plotNumber;
  String price;

  PlotMasterItem({
    required this.id,
    required this.projectName,
    required this.sectorName,
    required this.blockName,
    required this.sizeDisplayName,
    required this.plcName,
    required this.plotNumber,
    required this.price,
  });

  factory PlotMasterItem.fromJson(Map<String, dynamic> json) {
    return PlotMasterItem(
      id: json['id'] as String? ?? '',
      projectName: json['projectName'] as String? ?? '',
      sectorName: json['sectorName'] as String? ?? '',
      blockName: json['blockName'] as String? ?? '',
      sizeDisplayName: json['sizeDisplayName'] as String? ?? '',
      plcName: json['plcName'] as String? ?? '',
      plotNumber: json['plotNumber'] as String? ?? '',
      price: json['price'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectName': projectName,
        'sectorName': sectorName,
        'blockName': blockName,
        'sizeDisplayName': sizeDisplayName,
        'plcName': plcName,
        'plotNumber': plotNumber,
        'price': price,
      };
}

class BankMaster {
  final String id;
  String bankName;
  String branchName;
  String accountNumber;
  String ifscCode;

  BankMaster({
    required this.id,
    required this.bankName,
    required this.branchName,
    required this.accountNumber,
    required this.ifscCode,
  });

  factory BankMaster.fromJson(Map<String, dynamic> json) {
    return BankMaster(
      id: json['id'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      branchName: json['branchName'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
      ifscCode: json['ifscCode'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bankName': bankName,
        'branchName': branchName,
        'accountNumber': accountNumber,
        'ifscCode': ifscCode,
      };
}

class AccountHeadMaster {
  final String id;
  String headName;
  String headType; // 'Income', 'Expense', 'Asset', 'Liability'

  AccountHeadMaster({
    required this.id,
    required this.headName,
    required this.headType,
  });

  factory AccountHeadMaster.fromJson(Map<String, dynamic> json) {
    return AccountHeadMaster(
      id: json['id'] as String? ?? '',
      headName: json['headName'] as String? ?? '',
      headType: json['headType'] as String? ?? 'Income',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'headName': headName,
        'headType': headType,
      };
}
