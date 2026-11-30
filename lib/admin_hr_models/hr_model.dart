library;

/// Data models for the HR Management Module in Adi Shakti.

class EmployeeItem {
  final String id;
  final String empCode;
  String fullName;
  String designation;
  String department;
  String mobile;
  double basicSalary;

  EmployeeItem({
    required this.id,
    required this.empCode,
    required this.fullName,
    required this.designation,
    required this.department,
    required this.mobile,
    required this.basicSalary,
  });

  factory EmployeeItem.fromJson(Map<String, dynamic> json) {
    return EmployeeItem(
      id: json['id'] as String? ?? '',
      empCode: json['empCode'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      designation: json['designation'] as String? ?? '',
      department: json['department'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      basicSalary: (json['basicSalary'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'empCode': empCode,
        'fullName': fullName,
        'designation': designation,
        'department': department,
        'mobile': mobile,
        'basicSalary': basicSalary,
      };
}

class SalaryRecord {
  final String id;
  final String empCode;
  final String fullName;
  final String designation;
  final String department;
  final String paymentDate;
  final double basicPay;
  final double hra;
  final double conveyance;
  final double allowances;
  final double pfDeduction;
  final double taxDeduction;
  final double otherDeductions;
  final String status; // 'Processed', 'Paid', 'Pending'

  SalaryRecord({
    required this.id,
    required this.empCode,
    required this.fullName,
    required this.designation,
    required this.department,
    required this.paymentDate,
    required this.basicPay,
    required this.hra,
    required this.conveyance,
    required this.allowances,
    required this.pfDeduction,
    required this.taxDeduction,
    required this.otherDeductions,
    this.status = 'Paid',
  });

  double get grossSalary => basicPay + hra + conveyance + allowances;
  double get totalDeductions => pfDeduction + taxDeduction + otherDeductions;
  double get netSalary => grossSalary - totalDeductions;

  factory SalaryRecord.fromJson(Map<String, dynamic> json) {
    return SalaryRecord(
      id: json['id'] as String? ?? '',
      empCode: json['empCode'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      designation: json['designation'] as String? ?? '',
      department: json['department'] as String? ?? '',
      paymentDate: json['paymentDate'] as String? ?? '',
      basicPay: (json['basicPay'] as num?)?.toDouble() ?? 0.0,
      hra: (json['hra'] as num?)?.toDouble() ?? 0.0,
      conveyance: (json['conveyance'] as num?)?.toDouble() ?? 0.0,
      allowances: (json['allowances'] as num?)?.toDouble() ?? 0.0,
      pfDeduction: (json['pfDeduction'] as num?)?.toDouble() ?? 0.0,
      taxDeduction: (json['taxDeduction'] as num?)?.toDouble() ?? 0.0,
      otherDeductions: (json['otherDeductions'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'Paid',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'empCode': empCode,
        'fullName': fullName,
        'designation': designation,
        'department': department,
        'paymentDate': paymentDate,
        'basicPay': basicPay,
        'hra': hra,
        'conveyance': conveyance,
        'allowances': allowances,
        'pfDeduction': pfDeduction,
        'taxDeduction': taxDeduction,
        'otherDeductions': otherDeductions,
        'status': status,
      };
}

class SalarySlip {
  final String slipId;
  final String empCode;
  final String fullName;
  final String monthYear;
  final String paymentDate;
  final double netSalary;
  final String status;

  SalarySlip({
    required this.slipId,
    required this.empCode,
    required this.fullName,
    required this.monthYear,
    required this.paymentDate,
    required this.netSalary,
    required this.status,
  });

  factory SalarySlip.fromJson(Map<String, dynamic> json) {
    return SalarySlip(
      slipId: json['slipId'] as String? ?? '',
      empCode: json['empCode'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      monthYear: json['monthYear'] as String? ?? '',
      paymentDate: json['paymentDate'] as String? ?? '',
      netSalary: (json['netSalary'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'Paid',
    );
  }

  Map<String, dynamic> toJson() => {
        'slipId': slipId,
        'empCode': empCode,
        'fullName': fullName,
        'monthYear': monthYear,
        'paymentDate': paymentDate,
        'netSalary': netSalary,
        'status': status,
      };
}

class AttendanceItem {
  final String empCode;
  final String fullName;
  final String department;
  String status; // 'Present', 'Absent', 'Half Day', 'Leave'
  String date;
  String checkInTime;
  String checkOutTime;

  AttendanceItem({
    required this.empCode,
    required this.fullName,
    required this.department,
    this.status = 'Present',
    required this.date,
    this.checkInTime = '09:30 AM',
    this.checkOutTime = '06:30 PM',
  });

  factory AttendanceItem.fromJson(Map<String, dynamic> json) {
    return AttendanceItem(
      empCode: json['empCode'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      department: json['department'] as String? ?? '',
      status: json['status'] as String? ?? 'Present',
      date: json['date'] as String? ?? '',
      checkInTime: json['checkInTime'] as String? ?? '09:30 AM',
      checkOutTime: json['checkOutTime'] as String? ?? '06:30 PM',
    );
  }

  Map<String, dynamic> toJson() => {
        'empCode': empCode,
        'fullName': fullName,
        'department': department,
        'status': status,
        'date': date,
        'checkInTime': checkInTime,
        'checkOutTime': checkOutTime,
      };
}
