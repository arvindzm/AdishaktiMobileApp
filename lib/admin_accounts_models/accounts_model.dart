library;

/// Data models for the Accounts Module in Adi Shakti.

class PendingPaymentItem {
  final String srNo;
  final String associateDetails;
  final String customerDetails;
  final String plotInfo;
  final String paymentMode;
  final String transactionDetails;
  final double amount;
  String status; // 'Pending', 'Approved', 'Rejected'

  PendingPaymentItem({
    required this.srNo,
    required this.associateDetails,
    required this.customerDetails,
    required this.plotInfo,
    required this.paymentMode,
    required this.transactionDetails,
    required this.amount,
    this.status = 'Pending',
  });
}

class PendingPayoutItem {
  final String srNo;
  final String associateId;
  final String associateName;
  final double walletBalance;
  final double pendingAmount;
  final String status;

  PendingPayoutItem({
    required this.srNo,
    required this.associateId,
    required this.associateName,
    required this.walletBalance,
    required this.pendingAmount,
    this.status = 'Pending Payout',
  });
}

class TrialBalanceItem {
  final String srNo;
  final String date;
  final String narration;
  final double creditAmount;
  final double debitAmount;
  final double balance;

  TrialBalanceItem({
    required this.srNo,
    required this.date,
    required this.narration,
    required this.creditAmount,
    required this.debitAmount,
    required this.balance,
  });
}

class MemberDetails {
  final String memberId;
  final String memberName;
  final String email;
  final String mobile;
  final String address;
  final String accountNumber;
  final String bankName;
  final String ifscCode;
  final String aadhaarNo;
  final String panNo;

  MemberDetails({
    required this.memberId,
    required this.memberName,
    required this.email,
    required this.mobile,
    required this.address,
    required this.accountNumber,
    required this.bankName,
    required this.ifscCode,
    required this.aadhaarNo,
    required this.panNo,
  });
}

class AdvancePaymentRecord {
  final String paymentDate;
  final String memberDetails;
  final double amount;
  final String paymentMode;
  final String referenceBank;
  final String description;
  final String status;

  AdvancePaymentRecord({
    required this.paymentDate,
    required this.memberDetails,
    required this.amount,
    required this.paymentMode,
    required this.referenceBank,
    required this.description,
    this.status = 'Completed',
  });
}

class DayBookItem {
  final String srNo;
  final String nameAccountHead;
  final String date;
  final String narration;
  final String paymentMode;
  final String transactionDetails;
  final double debitAmount;
  final double creditAmount;
  final double balance;

  DayBookItem({
    required this.srNo,
    required this.nameAccountHead,
    required this.date,
    required this.narration,
    required this.paymentMode,
    required this.transactionDetails,
    required this.debitAmount,
    required this.creditAmount,
    required this.balance,
  });
}

class ExpenseRecord {
  final String id;
  final String loginId;
  final String accountHead;
  final String date;
  final double amount;
  final String paymentMode;
  final String narration;

  ExpenseRecord({
    required this.id,
    required this.loginId,
    required this.accountHead,
    required this.date,
    required this.amount,
    required this.paymentMode,
    required this.narration,
  });
}

class OtherIncomeRecord {
  final String id;
  final String associateId;
  final double amount;
  final String date;
  final String narration;

  OtherIncomeRecord({
    required this.id,
    required this.associateId,
    required this.amount,
    required this.date,
    required this.narration,
  });
}

class BalanceSheetItem {
  final String srNo;
  final String particular;
  final String transactionNo;
  final String transactionDate;
  final double debitAmount;
  final double creditAmount;
  final double balanceAmount;

  BalanceSheetItem({
    required this.srNo,
    required this.particular,
    required this.transactionNo,
    required this.transactionDate,
    required this.debitAmount,
    required this.creditAmount,
    required this.balanceAmount,
  });
}
