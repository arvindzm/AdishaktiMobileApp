library;

/// Data models for the 8-Step Masters Workflow in Adi Shakti Admin Panel.

class ProjectMaster {
  final String id;
  String name;
  String address;

  ProjectMaster({
    required this.id,
    required this.name,
    required this.address,
  });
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

  String get displayName => '${widthFt.toStringAsFixed(0)} x ${heightFt.toStringAsFixed(0)} (${areaSqFt.toStringAsFixed(0)} Sq.ft.)';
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
}
