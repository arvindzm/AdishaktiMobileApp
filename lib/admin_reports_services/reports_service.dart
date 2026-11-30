import 'dart:async';
import '../admin_reports_models/reports_model.dart';

/// Service handling data queries and operations for all 10 Report screens.
class ReportsService {
  // Payout Report Data
  static Future<List<PayoutReportItem>> fetchPayoutReport({String? payoutNo, DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      PayoutReportItem(srNo: '1', loginId: 'AS-10201', firstName: 'Albert', payoutNo: 'PO-2025-01', closingDate: '31/01/2025', directIncome: 45000.0, differenceIncome: 12000.0, grossAmount: 57000.0, tdsAmount: 2850.0),
      PayoutReportItem(srNo: '2', loginId: 'AS-10202', firstName: 'Dicky', payoutNo: 'PO-2025-01', closingDate: '31/01/2025', directIncome: 30000.0, differenceIncome: 8000.0, grossAmount: 38000.0, tdsAmount: 1900.0),
    ];
  }

  // Direct Payout Report Data
  static Future<List<DirectPayoutReportItem>> fetchDirectPayoutReport({String? payoutNo, DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      DirectPayoutReportItem(srNo: '1', associateCode: 'AS-10201', associateName: 'Albert Yoga', payoutNo: 'PO-2025-01', closingDate: '31/01/2025', selfBiz: 1500000.0, teamBiz: 3500000.0, directIncome: 45000.0, differenceIncome: 12000.0, grossAmount: 57000.0, tdsAmount: 2850.0),
      DirectPayoutReportItem(srNo: '2', associateCode: 'AS-10202', associateName: 'Dicky Carlo', payoutNo: 'PO-2025-01', closingDate: '31/01/2025', selfBiz: 1000000.0, teamBiz: 2000000.0, directIncome: 30000.0, differenceIncome: 8000.0, grossAmount: 38000.0, tdsAmount: 1900.0),
    ];
  }

  // Club Income Data
  static Future<List<ClubIncomeItem>> fetchClubIncome() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      ClubIncomeItem(srNo: '1', associateCode: 'AS-10201', associateName: 'Albert Yoga', clubName: 'Gold Star Club', target: 5000000.0, highestTeamBiz: 3500000.0, bestBusiness: 5000000.0, rewardStatus: 'Achieved'),
      ClubIncomeItem(srNo: '2', associateCode: 'AS-10202', associateName: 'Dicky Carlo', clubName: 'Silver Club', target: 3000000.0, highestTeamBiz: 2000000.0, bestBusiness: 3000000.0, rewardStatus: 'In Progress'),
    ];
  }

  // Collection Report Data
  static Future<List<CollectionReportItem>> fetchCollectionReport({DateTime? fromDate, DateTime? toDate, String? site, String? plotNo}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      CollectionReportItem(srNo: '1', plotHolder: 'Rajesh Kumar (CUST-1001)', associate: 'Albert Yoga (AS-10201)', propertyInfo: 'Green Valley Enclave - Plot #102', receiptNo: 'RCP-2025-101', paymentDate: '15/01/2025', mode: 'RTGS/NEFT', transactionDetails: 'Ref: RTGS98112233', amount: 500000.0),
      CollectionReportItem(srNo: '2', plotHolder: 'Sunita Sharma (CUST-1002)', associate: 'Adi Shakti Head Office', propertyInfo: 'Sunrise City - Plot #204', receiptNo: 'RCP-2025-102', paymentDate: '20/01/2025', mode: 'Cheque', transactionDetails: 'HDFC Chq #501920', amount: 600000.0),
    ];
  }

  // Due Installment Report Data
  static Future<List<DueInstallmentItem>> fetchDueInstallments({String? site, String? plotNo}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      DueInstallmentItem(srNo: '1', customerInfo: 'Rajesh Kumar (CUST-1001)', associateInfo: 'Albert Yoga (AS-10201)', plotInfo: 'Green Valley - Plot #102', bookingNo: 'BK-1001', totalBooking: 1500000.0, paidAmount: 1000000.0, dueAmount: 500000.0, dueDate: '15/02/2025'),
      DueInstallmentItem(srNo: '2', customerInfo: 'Anil Sharma (AJIC54343)', associateInfo: 'Dicky Carlo (AS-10202)', plotInfo: 'Residency - Plot #305', bookingNo: 'BK-1003', totalBooking: 2000000.0, paidAmount: 1500000.0, dueAmount: 500000.0, dueDate: '28/02/2025'),
    ];
  }

  // Cheque Bounce Report Data
  static Future<List<ChequeBounceItem>> fetchChequeBounceReport({String? site, String? plotNo}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      ChequeBounceItem(srNo: '1', plotHolder: 'Sunita Sharma (CUST-1002)', associate: 'Dicky Carlo (AS-10202)', propertyDetails: 'Sunrise City - Plot #204', receiptNo: 'RCP-2025-089', chequeDate: '10/01/2025', bankDetails: 'HDFC Bank - Chq #409182', amount: 150000.0, status: 'Bounced'),
    ];
  }

  // Bank Transactions Data
  static Future<List<BankTransactionItem>> fetchBankTransactions({String? bankName, DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      BankTransactionItem(srNo: '1', date: '15/01/2025', refTransNo: 'RTGS98112233', particular: 'Customer Plot Booking Advance', mode: 'RTGS/NEFT', bankName: 'State Bank of India', creditAmount: 500000.0, debitAmount: 0.0, balance: 2500000.0),
      BankTransactionItem(srNo: '2', date: '20/01/2025', refTransNo: 'CHQ-501920', particular: 'Kisan Land Acquisition Advance', mode: 'Cheque', bankName: 'HDFC Bank', creditAmount: 0.0, debitAmount: 200000.0, balance: 2300000.0),
    ];
  }

  // Self & Team Business Report Data
  static Future<List<BusinessReportItem>> fetchBusinessReport({String? associateId, DateTime? fromDate, DateTime? toDate}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      BusinessReportItem(bookingNo: 'BK-1001', customerName: 'Rajesh Kumar', associateCode: 'AS-10201', associateName: 'Albert Yoga', siteProject: 'Green Valley Enclave', plotDetails: 'Plot #102 (1200 Sq.ft.)', bookingAmount: 1500000.0, selfBiz: 1500000.0, teamBiz: 3500000.0),
      BusinessReportItem(bookingNo: 'BK-1002', customerName: 'Sunita Sharma', associateCode: 'AS-10202', associateName: 'Dicky Carlo', siteProject: 'Sunrise City Colony', plotDetails: 'Plot #204 (1500 Sq.ft.)', bookingAmount: 1800000.0, selfBiz: 1800000.0, teamBiz: 2000000.0),
    ];
  }

  // Plot Count Report Data
  static Future<List<PlotCountReportItem>> fetchPlotCountReport({String? siteProject}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      PlotCountReportItem(srNo: '1', siteProject: 'Green Valley Enclave', totalPlots: 120, bookedPlots: 85, registeredPlots: 45, allottedPlots: 35, totalAreaSqFt: 180000.0),
      PlotCountReportItem(srNo: '2', siteProject: 'Sunrise City Colony', totalPlots: 90, bookedPlots: 60, registeredPlots: 30, allottedPlots: 25, totalAreaSqFt: 135000.0),
      PlotCountReportItem(srNo: '3', siteProject: 'Adi Shakti Residency', totalPlots: 150, bookedPlots: 110, registeredPlots: 70, allottedPlots: 55, totalAreaSqFt: 225000.0),
    ];
  }

  // Monthly Payout Report Data
  static Future<List<MonthlyPayoutItem>> fetchMonthlyPayoutReport({String? associateId, String? month, String? year}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      MonthlyPayoutItem(loginId: 'AS-10201', name: 'Albert Yoga', percentage: 12.0, directIncome: 45000.0, differenceIncome: 12000.0, grossIncome: 57000.0, processingFee: 500.0, tds: 2850.0, selfBusiness: 1500000.0, teamBusiness: 3500000.0),
      MonthlyPayoutItem(loginId: 'AS-10202', name: 'Dicky Carlo', percentage: 10.0, directIncome: 30000.0, differenceIncome: 8000.0, grossIncome: 38000.0, processingFee: 500.0, tds: 1900.0, selfBusiness: 1000000.0, teamBusiness: 2000000.0),
    ];
  }
}
