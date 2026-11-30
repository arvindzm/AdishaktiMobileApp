library;

/// Data models for the Reports Module in Adi Shakti.

class PayoutReportItem {
  final String srNo;
  final String loginId;
  final String firstName;
  final String payoutNo;
  final String closingDate;
  final double directIncome;
  final double differenceIncome;
  final double grossAmount;
  final double tdsAmount;

  PayoutReportItem({
    required this.srNo,
    required this.loginId,
    required this.firstName,
    required this.payoutNo,
    required this.closingDate,
    required this.directIncome,
    required this.differenceIncome,
    required this.grossAmount,
    required this.tdsAmount,
  });

  double get netAmount => grossAmount - tdsAmount;
}

class DirectPayoutReportItem {
  final String srNo;
  final String associateCode;
  final String associateName;
  final String payoutNo;
  final String closingDate;
  final double selfBiz;
  final double teamBiz;
  final double directIncome;
  final double differenceIncome;
  final double grossAmount;
  final double tdsAmount;

  DirectPayoutReportItem({
    required this.srNo,
    required this.associateCode,
    required this.associateName,
    required this.payoutNo,
    required this.closingDate,
    required this.selfBiz,
    required this.teamBiz,
    required this.directIncome,
    required this.differenceIncome,
    required this.grossAmount,
    required this.tdsAmount,
  });
}

class ClubIncomeItem {
  final String srNo;
  final String associateCode;
  final String associateName;
  final String clubName;
  final double target;
  final double highestTeamBiz;
  final double bestBusiness;
  final String rewardStatus;

  ClubIncomeItem({
    required this.srNo,
    required this.associateCode,
    required this.associateName,
    required this.clubName,
    required this.target,
    required this.highestTeamBiz,
    required this.bestBusiness,
    required this.rewardStatus,
  });
}

class CollectionReportItem {
  final String srNo;
  final String plotHolder;
  final String associate;
  final String propertyInfo;
  final String receiptNo;
  final String paymentDate;
  final String mode;
  final String transactionDetails;
  final double amount;

  CollectionReportItem({
    required this.srNo,
    required this.plotHolder,
    required this.associate,
    required this.propertyInfo,
    required this.receiptNo,
    required this.paymentDate,
    required this.mode,
    required this.transactionDetails,
    required this.amount,
  });
}

class DueInstallmentItem {
  final String srNo;
  final String customerInfo;
  final String associateInfo;
  final String plotInfo;
  final String bookingNo;
  final double totalBooking;
  final double paidAmount;
  final double dueAmount;
  final String dueDate;

  DueInstallmentItem({
    required this.srNo,
    required this.customerInfo,
    required this.associateInfo,
    required this.plotInfo,
    required this.bookingNo,
    required this.totalBooking,
    required this.paidAmount,
    required this.dueAmount,
    required this.dueDate,
  });
}

class ChequeBounceItem {
  final String srNo;
  final String plotHolder;
  final String associate;
  final String propertyDetails;
  final String receiptNo;
  final String chequeDate;
  final String bankDetails;
  final double amount;
  final String status;

  ChequeBounceItem({
    required this.srNo,
    required this.plotHolder,
    required this.associate,
    required this.propertyDetails,
    required this.receiptNo,
    required this.chequeDate,
    required this.bankDetails,
    required this.amount,
    required this.status,
  });
}

class BankTransactionItem {
  final String srNo;
  final String date;
  final String refTransNo;
  final String particular;
  final String mode;
  final String bankName;
  final double creditAmount;
  final double debitAmount;
  final double balance;

  BankTransactionItem({
    required this.srNo,
    required this.date,
    required this.refTransNo,
    required this.particular,
    required this.mode,
    required this.bankName,
    required this.creditAmount,
    required this.debitAmount,
    required this.balance,
  });
}

class BusinessReportItem {
  final String bookingNo;
  final String customerName;
  final String associateCode;
  final String associateName;
  final String siteProject;
  final String plotDetails;
  final double bookingAmount;
  final double selfBiz;
  final double teamBiz;

  BusinessReportItem({
    required this.bookingNo,
    required this.customerName,
    required this.associateCode,
    required this.associateName,
    required this.siteProject,
    required this.plotDetails,
    required this.bookingAmount,
    required this.selfBiz,
    required this.teamBiz,
  });
}

class PlotCountReportItem {
  final String srNo;
  final String siteProject;
  final int totalPlots;
  final int bookedPlots;
  final int registeredPlots;
  final int allottedPlots;
  final double totalAreaSqFt;

  PlotCountReportItem({
    required this.srNo,
    required this.siteProject,
    required this.totalPlots,
    required this.bookedPlots,
    required this.registeredPlots,
    required this.allottedPlots,
    required this.totalAreaSqFt,
  });
}

class MonthlyPayoutItem {
  final String loginId;
  final String name;
  final double percentage;
  final double directIncome;
  final double differenceIncome;
  final double grossIncome;
  final double processingFee;
  final double tds;
  final double selfBusiness;
  final double teamBusiness;

  MonthlyPayoutItem({
    required this.loginId,
    required this.name,
    required this.percentage,
    required this.directIncome,
    required this.differenceIncome,
    required this.grossIncome,
    required this.processingFee,
    required this.tds,
    required this.selfBusiness,
    required this.teamBusiness,
  });

  double get netIncome => grossIncome - processingFee - tds;
}
