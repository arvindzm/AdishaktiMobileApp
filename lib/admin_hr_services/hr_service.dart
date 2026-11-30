import 'dart:async';
import '../admin_hr_models/hr_model.dart';

/// Service handling data operations and backend service calls for HR Management.
class HrService {
  static final List<EmployeeItem> _employeeDatabase = [
    EmployeeItem(
      id: 'E101',
      empCode: 'EMP-1001',
      fullName: 'Rajesh Sharma',
      designation: 'General Manager',
      department: 'Management',
      mobile: '9876543210',
      basicSalary: 45000.0,
    ),
    EmployeeItem(
      id: 'E102',
      empCode: 'EMP-1002',
      fullName: 'Sunita Verma',
      designation: 'Senior Accountant',
      department: 'Accounts',
      mobile: '9123456789',
      basicSalary: 32000.0,
    ),
    EmployeeItem(
      id: 'E103',
      empCode: 'EMP-1003',
      fullName: 'Amitabh Gupta',
      designation: 'Site Engineer',
      department: 'Projects & Construction',
      mobile: '9811223344',
      basicSalary: 38000.0,
    ),
    EmployeeItem(
      id: 'E104',
      empCode: 'EMP-1004',
      fullName: 'Pooja Saxena',
      designation: 'HR Executive',
      department: 'Human Resources',
      mobile: '9765432109',
      basicSalary: 28000.0,
    ),
  ];

  static final List<SalaryRecord> _salaryDatabase = [
    SalaryRecord(
      id: 'SAL-2025-01',
      empCode: 'EMP-1001',
      fullName: 'Rajesh Sharma',
      designation: 'General Manager',
      department: 'Management',
      paymentDate: '31/01/2025',
      basicPay: 45000.0,
      hra: 15000.0,
      conveyance: 5000.0,
      allowances: 3000.0,
      pfDeduction: 5400.0,
      taxDeduction: 2500.0,
      otherDeductions: 1000.0,
      status: 'Paid',
    ),
    SalaryRecord(
      id: 'SAL-2025-02',
      empCode: 'EMP-1002',
      fullName: 'Sunita Verma',
      designation: 'Senior Accountant',
      department: 'Accounts',
      paymentDate: '31/01/2025',
      basicPay: 32000.0,
      hra: 10000.0,
      conveyance: 3500.0,
      allowances: 2000.0,
      pfDeduction: 3840.0,
      taxDeduction: 1500.0,
      otherDeductions: 500.0,
      status: 'Paid',
    ),
  ];

  static final List<AttendanceItem> _attendanceDatabase = [
    AttendanceItem(empCode: 'EMP-1001', fullName: 'Rajesh Sharma', department: 'Management', date: '01/02/2025', status: 'Present', checkInTime: '09:25 AM', checkOutTime: '06:30 PM'),
    AttendanceItem(empCode: 'EMP-1002', fullName: 'Sunita Verma', department: 'Accounts', date: '01/02/2025', status: 'Present', checkInTime: '09:30 AM', checkOutTime: '06:25 PM'),
    AttendanceItem(empCode: 'EMP-1003', fullName: 'Amitabh Gupta', department: 'Projects', date: '01/02/2025', status: 'Half Day', checkInTime: '09:35 AM', checkOutTime: '01:30 PM'),
    AttendanceItem(empCode: 'EMP-1004', fullName: 'Pooja Saxena', department: 'Human Resources', date: '01/02/2025', status: 'Leave', checkInTime: '-', checkOutTime: '-'),
  ];

  /// Returns list of active employees.
  static Future<List<EmployeeItem>> fetchEmployees() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _employeeDatabase;
  }

  /// Fetches calculated salary breakdown for a specific employee.
  static Future<SalaryRecord?> fetchEmployeeSalary(String empCode, String paymentDate) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final existingIndex = _salaryDatabase.indexWhere((s) => s.empCode.toUpperCase() == empCode.toUpperCase());
    if (existingIndex != -1) {
      return _salaryDatabase[existingIndex];
    }

    final emp = _employeeDatabase.firstWhere(
      (e) => e.empCode.toUpperCase() == empCode.toUpperCase(),
      orElse: () => _employeeDatabase.first,
    );

    final basic = emp.basicSalary;
    final hra = basic * 0.35;
    final conveyance = 4000.0;
    final allowances = 2500.0;
    final pf = basic * 0.12;
    final tax = basic > 35000 ? 2000.0 : 1000.0;

    return SalaryRecord(
      id: 'SAL-${DateTime.now().millisecondsSinceEpoch}',
      empCode: emp.empCode,
      fullName: emp.fullName,
      designation: emp.designation,
      department: emp.department,
      paymentDate: paymentDate,
      basicPay: basic,
      hra: hra,
      conveyance: conveyance,
      allowances: allowances,
      pfDeduction: pf,
      taxDeduction: tax,
      otherDeductions: 500.0,
      status: 'Paid',
    );
  }

  /// Fetches salary slips list within date range.
  static Future<List<SalarySlip>> fetchSalarySlips({DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      SalarySlip(slipId: 'SLIP-202501-1001', empCode: 'EMP-1001', fullName: 'Rajesh Sharma', monthYear: 'January 2025', paymentDate: '31/01/2025', netSalary: 59100.0, status: 'Paid'),
      SalarySlip(slipId: 'SLIP-202501-1002', empCode: 'EMP-1002', fullName: 'Sunita Verma', monthYear: 'January 2025', paymentDate: '31/01/2025', netSalary: 41660.0, status: 'Paid'),
      SalarySlip(slipId: 'SLIP-202501-1003', empCode: 'EMP-1003', fullName: 'Amitabh Gupta', monthYear: 'January 2025', paymentDate: '31/01/2025', netSalary: 48200.0, status: 'Paid'),
    ];
  }

  /// Saves daily employee attendance entries.
  static Future<bool> saveAttendance(List<AttendanceItem> attendanceList) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _attendanceDatabase.insertAll(0, attendanceList);
    return true;
  }

  /// Fetches attendance records with optional search filter.
  static Future<List<AttendanceItem>> fetchAttendanceReport({String? query, DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (query == null || query.trim().isEmpty) {
      return _attendanceDatabase;
    }
    final clean = query.trim().toLowerCase();
    return _attendanceDatabase.where((item) =>
      item.fullName.toLowerCase().contains(clean) ||
      item.empCode.toLowerCase().contains(clean) ||
      item.department.toLowerCase().contains(clean) ||
      item.status.toLowerCase().contains(clean)
    ).toList();
  }
}
