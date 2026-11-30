class PayoutLedgerItem {
  final int srNo;
  final String date;
  final String particulars;
  final String paymentMode;
  final String referenceNo;
  final String credit;
  final String debit;
  final String netBalance;

  const PayoutLedgerItem({
    required this.srNo,
    required this.date,
    required this.particulars,
    required this.paymentMode,
    required this.referenceNo,
    required this.credit,
    required this.debit,
    required this.netBalance,
  });

  static List<PayoutLedgerItem> get sampleLedger => const [
        PayoutLedgerItem(
          srNo: 1,
          date: '14 Feb 2025',
          particulars: 'Direct Plot Commission (P-42)',
          paymentMode: 'System Credit',
          referenceNo: 'TXN-890124',
          credit: '₹ 17,000.00',
          debit: '₹ 0.00',
          netBalance: '₹ 18,500.00',
        ),
        PayoutLedgerItem(
          srNo: 2,
          date: '10 Feb 2025',
          particulars: 'TDS Deduction (5%)',
          paymentMode: 'System Debit',
          referenceNo: 'TDS-2025-02',
          credit: '₹ 0.00',
          debit: '₹ 850.00',
          netBalance: '₹ 1,500.00',
        ),
        PayoutLedgerItem(
          srNo: 3,
          date: '05 Feb 2025',
          particulars: 'Admin Service Fee (5%)',
          paymentMode: 'System Debit',
          referenceNo: 'ADM-2025-02',
          credit: '₹ 0.00',
          debit: '₹ 850.00',
          netBalance: '₹ 2,350.00',
        ),
        PayoutLedgerItem(
          srNo: 4,
          date: '28 Jan 2025',
          particulars: 'Binary Leg Matching Bonus',
          paymentMode: 'System Credit',
          referenceNo: 'TXN-781042',
          credit: '₹ 5,000.00',
          debit: '₹ 0.00',
          netBalance: '₹ 3,200.00',
        ),
      ];
}

class PayoutReportItem {
  final int srNo;
  final String loginId;
  final String firstName;
  final String payoutNo;
  final String closingDate;
  final String directIncome;
  final String levelIncome;
  final String teamIncome;
  final String otherIncome;
  final String grossAmount;
  final String adminCharges;
  final String tdsAmount;
  final String netPayable;

  const PayoutReportItem({
    required this.srNo,
    required this.loginId,
    required this.firstName,
    required this.payoutNo,
    required this.closingDate,
    required this.directIncome,
    required this.levelIncome,
    required this.teamIncome,
    required this.otherIncome,
    required this.grossAmount,
    required this.adminCharges,
    required this.tdsAmount,
    required this.netPayable,
  });

  static List<PayoutReportItem> get sampleReports => const [
        PayoutReportItem(
          srNo: 1,
          loginId: 'AS-10294',
          firstName: 'Rajesh',
          payoutNo: 'PAY-2025-02',
          closingDate: '15 Feb 2025',
          directIncome: '₹ 17,000.00',
          levelIncome: '₹ 5,000.00',
          teamIncome: '₹ 3,500.00',
          otherIncome: '₹ 500.00',
          grossAmount: '₹ 26,000.00',
          adminCharges: '₹ 1,300.00',
          tdsAmount: '₹ 1,300.00',
          netPayable: '₹ 23,400.00',
        ),
        PayoutReportItem(
          srNo: 2,
          loginId: 'AS-10294',
          firstName: 'Rajesh',
          payoutNo: 'PAY-2025-01',
          closingDate: '31 Jan 2025',
          directIncome: '₹ 24,000.00',
          levelIncome: '₹ 8,000.00',
          teamIncome: '₹ 4,000.00',
          otherIncome: '₹ 0.00',
          grossAmount: '₹ 36,000.00',
          adminCharges: '₹ 1,800.00',
          tdsAmount: '₹ 1,800.00',
          netPayable: '₹ 32,400.00',
        ),
        PayoutReportItem(
          srNo: 3,
          loginId: 'AS-10294',
          firstName: 'Rajesh',
          payoutNo: 'PAY-2024-12',
          closingDate: '31 Dec 2024',
          directIncome: '₹ 15,000.00',
          levelIncome: '₹ 3,000.00',
          teamIncome: '₹ 2,000.00',
          otherIncome: '₹ 1,000.00',
          grossAmount: '₹ 21,000.00',
          adminCharges: '₹ 1,050.00',
          tdsAmount: '₹ 1,050.00',
          netPayable: '₹ 18,900.00',
        ),
      ];
}

class AdvancePaymentItem {
  final int srNo;
  final String paymentDate;
  final String associateId;
  final String associateName;
  final String paymentMode;
  final String bankDetails;
  final String description;
  final String amount;

  const AdvancePaymentItem({
    required this.srNo,
    required this.paymentDate,
    required this.associateId,
    required this.associateName,
    required this.paymentMode,
    required this.bankDetails,
    required this.description,
    required this.amount,
  });

  static List<AdvancePaymentItem> get sampleAdvanceList => const [
        AdvancePaymentItem(
          srNo: 1,
          paymentDate: '10 Feb 2025',
          associateId: 'AS-10294',
          associateName: 'Rajesh Sharma',
          paymentMode: 'Bank Transfer (IMPS)',
          bankDetails: 'SBI (A/C: ****3645)',
          description: 'Field Event & Client Transport Advance',
          amount: '₹ 5,000.00',
        ),
        AdvancePaymentItem(
          srNo: 2,
          paymentDate: '25 Jan 2025',
          associateId: 'AS-10294',
          associateName: 'Rajesh Sharma',
          paymentMode: 'UPI Transfer',
          bankDetails: 'GPay / HDFC (A/C: ****8912)',
          description: 'Plot Booking Assistance Advance',
          amount: '₹ 2,500.00',
        ),
      ];
}
