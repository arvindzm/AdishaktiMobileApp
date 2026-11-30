library;

/// Data models for the Financial Ledger Management Module in Adi Shakti.

class AssociateLedgerItem {
  final String id;
  final String associateCode;
  String associateName;
  String designation;
  double totalCommission;
  double totalPaid;

  AssociateLedgerItem({
    required this.id,
    required this.associateCode,
    required this.associateName,
    required this.designation,
    required this.totalCommission,
    required this.totalPaid,
  });

  double get balanceAmount => totalCommission - totalPaid;

  factory AssociateLedgerItem.fromJson(Map<String, dynamic> json) {
    return AssociateLedgerItem(
      id: json['id'] as String? ?? '',
      associateCode: json['associateCode'] as String? ?? '',
      associateName: json['associateName'] as String? ?? '',
      designation: json['designation'] as String? ?? 'Senior Associate',
      totalCommission: (json['totalCommission'] as num?)?.toDouble() ?? 0.0,
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'associateCode': associateCode,
        'associateName': associateName,
        'designation': designation,
        'totalCommission': totalCommission,
        'totalPaid': totalPaid,
      };
}

class EmployeeLedgerItem {
  final String id;
  final String empCode;
  String empName;
  String designation;
  String department;
  double grossSalary;
  double totalAdvance;

  EmployeeLedgerItem({
    required this.id,
    required this.empCode,
    required this.empName,
    required this.designation,
    required this.department,
    required this.grossSalary,
    required this.totalAdvance,
  });

  double get netBalance => grossSalary - totalAdvance;

  factory EmployeeLedgerItem.fromJson(Map<String, dynamic> json) {
    return EmployeeLedgerItem(
      id: json['id'] as String? ?? '',
      empCode: json['empCode'] as String? ?? '',
      empName: json['empName'] as String? ?? '',
      designation: json['designation'] as String? ?? '',
      department: json['department'] as String? ?? '',
      grossSalary: (json['grossSalary'] as num?)?.toDouble() ?? 0.0,
      totalAdvance: (json['totalAdvance'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'empCode': empCode,
        'empName': empName,
        'designation': designation,
        'department': department,
        'grossSalary': grossSalary,
        'totalAdvance': totalAdvance,
      };
}

class CustomerLedgerItem {
  final String id;
  final String customerId;
  String customerName;
  String propertyName;
  String plotNumber;
  double totalPlotCost;
  double totalReceived;

  CustomerLedgerItem({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.propertyName,
    required this.plotNumber,
    required this.totalPlotCost,
    required this.totalReceived,
  });

  double get balanceDue => totalPlotCost - totalReceived;

  factory CustomerLedgerItem.fromJson(Map<String, dynamic> json) {
    return CustomerLedgerItem(
      id: json['id'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      propertyName: json['propertyName'] as String? ?? '',
      plotNumber: json['plotNumber'] as String? ?? '',
      totalPlotCost: (json['totalPlotCost'] as num?)?.toDouble() ?? 0.0,
      totalReceived: (json['totalReceived'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'customerName': customerName,
        'propertyName': propertyName,
        'plotNumber': plotNumber,
        'totalPlotCost': totalPlotCost,
        'totalReceived': totalReceived,
      };
}

class FinancialTransaction {
  final String id;
  final String transactionDate;
  final String particular;
  final double creditAmount;
  final double debitAmount;
  final String mode;
  final String narration;

  FinancialTransaction({
    required this.id,
    required this.transactionDate,
    required this.particular,
    required this.creditAmount,
    required this.debitAmount,
    required this.mode,
    required this.narration,
  });

  factory FinancialTransaction.fromJson(Map<String, dynamic> json) {
    return FinancialTransaction(
      id: json['id'] as String? ?? '',
      transactionDate: json['transactionDate'] as String? ?? '',
      particular: json['particular'] as String? ?? '',
      creditAmount: (json['creditAmount'] as num?)?.toDouble() ?? 0.0,
      debitAmount: (json['debitAmount'] as num?)?.toDouble() ?? 0.0,
      mode: json['mode'] as String? ?? 'RTGS/NEFT',
      narration: json['narration'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'transactionDate': transactionDate,
        'particular': particular,
        'creditAmount': creditAmount,
        'debitAmount': debitAmount,
        'mode': mode,
        'narration': narration,
      };
}
