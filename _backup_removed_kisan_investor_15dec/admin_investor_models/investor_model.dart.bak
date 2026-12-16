library;

/// Data models for the Investor Management Module in Adi Shakti.

class InvestorRecord {
  final String id;
  final String investorId; // e.g. INV-1001
  String firstName;
  String lastName;
  String companyName;
  String investorType; // 'Individual', 'Institutional', 'Corporate', 'Partner'
  String interestType; // 'Fixed Monthly', 'Compound Annual', 'Profit Sharing', 'Equity'
  String mobile;
  String email;
  double investorPercentage;
  String address;
  String joiningDate;
  String status; // 'Active', 'Inactive'

  InvestorRecord({
    required this.id,
    required this.investorId,
    required this.firstName,
    this.lastName = '',
    this.companyName = '',
    required this.investorType,
    required this.interestType,
    required this.mobile,
    required this.email,
    required this.investorPercentage,
    required this.address,
    required this.joiningDate,
    this.status = 'Active',
  });

  String get displayName {
    if (companyName.isNotEmpty) {
      return lastName.isNotEmpty ? '$firstName $lastName ($companyName)' : '$firstName ($companyName)';
    }
    return lastName.isNotEmpty ? '$firstName $lastName' : firstName;
  }

  factory InvestorRecord.fromJson(Map<String, dynamic> json) {
    return InvestorRecord(
      id: json['id'] as String? ?? '',
      investorId: json['investorId'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      investorType: json['investorType'] as String? ?? 'Individual',
      interestType: json['interestType'] as String? ?? 'Fixed Monthly',
      mobile: json['mobile'] as String? ?? '',
      email: json['email'] as String? ?? '',
      investorPercentage: (json['investorPercentage'] as num?)?.toDouble() ?? 0.0,
      address: json['address'] as String? ?? '',
      joiningDate: json['joiningDate'] as String? ?? '',
      status: json['status'] as String? ?? 'Active',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'investorId': investorId,
        'firstName': firstName,
        'lastName': lastName,
        'companyName': companyName,
        'investorType': investorType,
        'interestType': interestType,
        'mobile': mobile,
        'email': email,
        'investorPercentage': investorPercentage,
        'address': address,
        'joiningDate': joiningDate,
        'status': status,
      };
}

class InvestorLedgerTransaction {
  final String id;
  final String investorId;
  final String transactionDate;
  final String particular;
  final double creditAmount;
  final double debitAmount;
  final String mode;
  final String narration;

  InvestorLedgerTransaction({
    required this.id,
    required this.investorId,
    required this.transactionDate,
    this.particular = 'Capital Investment Deposit',
    required this.creditAmount,
    required this.debitAmount,
    required this.mode,
    required this.narration,
  });

  factory InvestorLedgerTransaction.fromJson(Map<String, dynamic> json) {
    return InvestorLedgerTransaction(
      id: json['id'] as String? ?? '',
      investorId: json['investorId'] as String? ?? '',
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
        'investorId': investorId,
        'transactionDate': transactionDate,
        'particular': particular,
        'creditAmount': creditAmount,
        'debitAmount': debitAmount,
        'mode': mode,
        'narration': narration,
      };
}
