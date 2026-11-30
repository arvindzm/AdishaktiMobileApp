import 'dart:async';
import '../admin_accounts_models/accounts_model.dart';

/// Service handling data queries and operations for all 9 Accounts screens.
class AccountsService {
  // Pending Payments Data
  static Future<List<PendingPaymentItem>> fetchPendingPayments({String? query}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      PendingPaymentItem(srNo: '1', associateDetails: 'Albert Yoga (AS-10201)', customerDetails: 'Rajesh Kumar (CUST-1001)', plotInfo: 'Green Valley - Plot #102', paymentMode: 'RTGS/NEFT', transactionDetails: 'Ref: RTGS98112233', amount: 500000.0, status: 'Pending'),
      PendingPaymentItem(srNo: '2', associateDetails: 'Dicky Carlo (AS-10202)', customerDetails: 'Sunita Sharma (CUST-1002)', plotInfo: 'Sunrise City - Plot #204', paymentMode: 'Cheque', transactionDetails: 'HDFC Chq #501920', amount: 600000.0, status: 'Pending'),
    ];
  }

  // Payout Balances Data
  static Future<List<PendingPayoutItem>> fetchPendingPayouts() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      PendingPayoutItem(srNo: '1', associateId: 'AS-10201', associateName: 'Albert Yoga', walletBalance: 240000.0, pendingAmount: 57000.0, status: 'Pending Payout'),
      PendingPayoutItem(srNo: '2', associateId: 'AS-10202', associateName: 'Dicky Carlo', walletBalance: 120000.0, pendingAmount: 38000.0, status: 'Pending Payout'),
    ];
  }

  static Future<bool> runPayoutClosing() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  // Trial Balance Data
  static Future<List<TrialBalanceItem>> fetchTrialBalance({DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      TrialBalanceItem(srNo: '1', date: '15/01/2025', narration: 'Plot Sales Income Collection', creditAmount: 1500000.0, debitAmount: 0.0, balance: 1500000.0),
      TrialBalanceItem(srNo: '2', date: '20/01/2025', narration: 'Site Maintenance & Office Expenses', creditAmount: 0.0, debitAmount: 45000.0, balance: 1455000.0),
    ];
  }

  // Member Details Lookup for Advance Payment
  static Future<MemberDetails?> fetchMemberDetails(String memberId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MemberDetails(
      memberId: memberId,
      memberName: 'Albert Yoga',
      email: 'albert.yoga@adishakti.com',
      mobile: '9876543210',
      address: 'Sector 4, Main Highway, City',
      accountNumber: '30981122334',
      bankName: 'State Bank of India',
      ifscCode: 'SBIN0001020',
      aadhaarNo: 'XXXX-XXXX-1020',
      panNo: 'ABCDE1234F',
    );
  }

  static Future<bool> submitAdvancePayment(AdvancePaymentRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    return true;
  }

  // Advance Payment List Data
  static Future<List<AdvancePaymentRecord>> fetchAdvancePaymentList() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      AdvancePaymentRecord(paymentDate: '15/01/2025', memberDetails: 'Albert Yoga (AS-10201)', amount: 25000.0, paymentMode: 'RTGS/NEFT', referenceBank: 'State Bank of India (Ref #981102)', description: 'Site travel advance', status: 'Completed'),
      AdvancePaymentRecord(paymentDate: '22/01/2025', memberDetails: 'Dicky Carlo (AS-10202)', amount: 15000.0, paymentMode: 'Cheque', referenceBank: 'HDFC Bank (Chq #501920)', description: 'Client meeting expense advance', status: 'Completed'),
    ];
  }

  // Day Book Data
  static Future<List<DayBookItem>> fetchDayBook({DateTime? fromDate, DateTime? toDate, String? headType}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      DayBookItem(srNo: '1', nameAccountHead: 'Plot Sales Income', date: '01/02/2025', narration: 'Plot #102 Installment Receipt', paymentMode: 'RTGS/NEFT', transactionDetails: 'Ref #RTGS98112233', debitAmount: 0.0, creditAmount: 500000.0, balance: 2500000.0),
      DayBookItem(srNo: '2', nameAccountHead: 'Office Electricity Expense', date: '01/02/2025', narration: 'Monthly Bill Payment', paymentMode: 'UPI', transactionDetails: 'UPI Ref #891023', debitAmount: 12500.0, creditAmount: 0.0, balance: 2487500.0),
    ];
  }

  // Save Expense Entry
  static Future<bool> saveExpense(ExpenseRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    return true;
  }

  // Credit Other Income
  static Future<bool> saveOtherIncome(OtherIncomeRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    return true;
  }

  // Balance Sheet Data
  static Future<List<BalanceSheetItem>> fetchBalanceSheet() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      BalanceSheetItem(srNo: '1', particular: 'Land Assets - Green Valley Enclave', transactionNo: 'AST-1001', transactionDate: '01/01/2025', debitAmount: 15000000.0, creditAmount: 0.0, balanceAmount: 15000000.0),
      BalanceSheetItem(srNo: '2', particular: 'Customer Advance Bookings Liability', transactionNo: 'LIA-2001', transactionDate: '15/01/2025', debitAmount: 0.0, creditAmount: 5000000.0, balanceAmount: 10000000.0),
    ];
  }
}
