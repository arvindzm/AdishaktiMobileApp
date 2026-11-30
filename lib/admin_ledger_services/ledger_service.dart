import 'dart:async';
import '../admin_ledger_models/ledger_model.dart';

/// Service handling data operations and backend service queries for Financial Ledgers.
class LedgerService {
  // Mock Associate Ledger Database
  static final Map<String, AssociateLedgerItem> _associates = {
    'AS-10001': AssociateLedgerItem(id: 'LEG-A1', associateCode: 'AS-10001', associateName: 'Adi Shakti Head Office', designation: 'Managing Director', totalCommission: 850000.0, totalPaid: 650000.0),
    'AS-10201': AssociateLedgerItem(id: 'LEG-A2', associateCode: 'AS-10201', associateName: 'Albert Yoga', designation: 'Senior Associate', totalCommission: 320000.0, totalPaid: 240000.0),
    'AS-10202': AssociateLedgerItem(id: 'LEG-A3', associateCode: 'AS-10202', associateName: 'Dicky Carlo', designation: 'Executive Associate', totalCommission: 180000.0, totalPaid: 120000.0),
  };

  static final Map<String, List<FinancialTransaction>> _associateTransactions = {
    'AS-10201': [
      FinancialTransaction(id: 'ATXN-101', transactionDate: '15/01/2024', particular: 'Direct Sale Commission - Plot #102', creditAmount: 200000.0, debitAmount: 0.0, mode: 'Credit Note', narration: 'Green Valley Enclave Plot Sale Commission'),
      FinancialTransaction(id: 'ATXN-102', transactionDate: '20/02/2024', particular: 'Monthly Commission Payout', creditAmount: 0.0, debitAmount: 150000.0, mode: 'Bank Transfer', narration: 'HDFC Bank - Ref #901283'),
      FinancialTransaction(id: 'ATXN-103', transactionDate: '10/05/2024', particular: 'Override Commission - Team Sale', creditAmount: 120000.0, debitAmount: 0.0, mode: 'Credit Note', narration: 'Sunrise City Phase 1 Override'),
      FinancialTransaction(id: 'ATXN-104', transactionDate: '01/06/2024', particular: 'Advance Payout Withdrawal', creditAmount: 0.0, debitAmount: 90000.0, mode: 'RTGS/NEFT', narration: 'SBI Ref #7819230'),
    ],
  };

  // Mock Employee Ledger Database
  static final Map<String, EmployeeLedgerItem> _employees = {
    'EMP-1001': EmployeeLedgerItem(id: 'LEG-E1', empCode: 'EMP-1001', empName: 'Rajesh Sharma', designation: 'General Manager', department: 'Management', grossSalary: 68000.0, totalAdvance: 15000.0),
    'EMP-1002': EmployeeLedgerItem(id: 'LEG-E2', empCode: 'EMP-1002', empName: 'Sunita Verma', designation: 'Senior Accountant', department: 'Accounts', grossSalary: 47500.0, totalAdvance: 5000.0),
  };

  static final Map<String, List<FinancialTransaction>> _employeeTransactions = {
    'EMP-1001': [
      FinancialTransaction(id: 'ETXN-101', transactionDate: '31/01/2025', particular: 'Monthly Gross Salary - January 2025', creditAmount: 68000.0, debitAmount: 0.0, mode: 'Bank Transfer', narration: 'Monthly Salary Credit'),
      FinancialTransaction(id: 'ETXN-102', transactionDate: '10/01/2025', particular: 'Festival Advance Payment', creditAmount: 0.0, debitAmount: 15000.0, mode: 'RTGS/NEFT', narration: 'Salary Advance Sanctioned'),
    ],
  };

  // Mock Customer Ledger Database
  static final Map<String, CustomerLedgerItem> _customers = {
    'CUST-1001': CustomerLedgerItem(id: 'LEG-C1', customerId: 'CUST-1001', customerName: 'Rajesh Kumar', propertyName: 'Green Valley Enclave', plotNumber: 'Plot #102', totalPlotCost: 1500000.0, totalReceived: 1000000.0),
    'CUST-1002': CustomerLedgerItem(id: 'LEG-C2', customerId: 'CUST-1002', customerName: 'Sunita Sharma', propertyName: 'Sunrise City Colony', plotNumber: 'Plot #204', totalPlotCost: 1800000.0, totalReceived: 1200000.0),
    'AJIC54343': CustomerLedgerItem(id: 'LEG-C3', customerId: 'AJIC54343', customerName: 'Anil Sharma', propertyName: 'Adi Shakti Residency', plotNumber: 'Plot #305', totalPlotCost: 2000000.0, totalReceived: 1500000.0),
  };

  static final Map<String, List<FinancialTransaction>> _customerTransactions = {
    'CUST-1001': [
      FinancialTransaction(id: 'CTXN-101', transactionDate: '15/01/2024', particular: 'Plot Booking Advance Receipt', creditAmount: 500000.0, debitAmount: 0.0, mode: 'RTGS/NEFT', narration: 'Ref #RTGS98112233'),
      FinancialTransaction(id: 'CTXN-102', transactionDate: '20/02/2024', particular: 'First Installment Receipt', creditAmount: 500000.0, debitAmount: 0.0, mode: 'Cheque', narration: 'Cheque #501920 - HDFC Bank'),
    ],
    'AJIC54343': [
      FinancialTransaction(id: 'CTXN-301', transactionDate: '10/05/2024', particular: 'Initial Deposit Receipt', creditAmount: 1000000.0, debitAmount: 0.0, mode: 'RTGS/NEFT', narration: 'Ref #RTGS50192833'),
      FinancialTransaction(id: 'CTXN-302', transactionDate: '01/08/2024', particular: 'Second Installment Payment', creditAmount: 500000.0, debitAmount: 0.0, mode: 'Bank Transfer', narration: 'Ref #ICICI891023'),
    ],
  };

  /// Searches associate financial details and returns summary + transactions.
  static Future<Map<String, dynamic>?> searchAssociateLedger(String query) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final clean = query.trim().toUpperCase();
    if (clean.isEmpty) return null;

    AssociateLedgerItem? item;
    if (_associates.containsKey(clean)) {
      item = _associates[clean];
    } else {
      try {
        item = _associates.values.firstWhere((a) => a.associateName.toUpperCase().contains(clean));
      } catch (_) {
        item = _associates.values.first;
      }
    }

    final txns = _associateTransactions[item?.associateCode] ?? (_associateTransactions.isNotEmpty ? _associateTransactions.values.first : []);
    return {
      'associate': item,
      'transactions': txns,
    };
  }

  /// Searches employee financial details and returns summary + transactions.
  static Future<Map<String, dynamic>?> searchEmployeeLedger(String empCode) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final clean = empCode.trim().toUpperCase();
    if (clean.isEmpty) return null;

    EmployeeLedgerItem? item;
    if (_employees.containsKey(clean)) {
      item = _employees[clean];
    } else {
      try {
        item = _employees.values.firstWhere((e) => e.empName.toUpperCase().contains(clean));
      } catch (_) {
        item = _employees.values.first;
      }
    }

    final txns = _employeeTransactions[item?.empCode] ?? (_employeeTransactions.isNotEmpty ? _employeeTransactions.values.first : []);
    return {
      'employee': item,
      'transactions': txns,
    };
  }

  /// Searches customer financial details and returns summary + transactions.
  static Future<Map<String, dynamic>?> searchCustomerLedger(String customerId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final clean = customerId.trim().toUpperCase();
    if (clean.isEmpty) return null;

    CustomerLedgerItem? item;
    if (_customers.containsKey(clean)) {
      item = _customers[clean];
    } else {
      try {
        item = _customers.values.firstWhere((c) => c.customerName.toUpperCase().contains(clean));
      } catch (_) {
        item = _customers.values.first;
      }
    }

    final txns = _customerTransactions[item?.customerId] ?? (_customerTransactions.isNotEmpty ? _customerTransactions.values.first : []);
    return {
      'customer': item,
      'transactions': txns,
    };
  }
}
