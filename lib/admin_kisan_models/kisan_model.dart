library;

/// Data models for the Kisan Management Module in Adi Shakti.

class KisanRecord {
  final String id;
  final String kisanCode; // e.g. KSN-1001
  String name;
  String khasraNo;
  String address;
  double areaSqFt;
  double ratePerSqFt;
  double paidAmount;
  String narration;
  String paymentDate;
  String paymentMode; // 'Cheque', 'RTGS/NEFT', 'Cash', 'UPI'
  String transactionNo;
  String transactionDate;
  String bankName;
  String bankBranch;
  String status; // 'Active', 'Closed'

  KisanRecord({
    required this.id,
    required this.kisanCode,
    required this.name,
    required this.khasraNo,
    required this.address,
    required this.areaSqFt,
    required this.ratePerSqFt,
    required this.paidAmount,
    required this.narration,
    required this.paymentDate,
    required this.paymentMode,
    this.transactionNo = '',
    this.transactionDate = '',
    this.bankName = '',
    this.bankBranch = '',
    this.status = 'Active',
  });

  double get totalAmount => areaSqFt * ratePerSqFt;
  double get balanceAmount => totalAmount - paidAmount;

  factory KisanRecord.fromJson(Map<String, dynamic> json) {
    return KisanRecord(
      id: json['id'] as String? ?? '',
      kisanCode: json['kisanCode'] as String? ?? '',
      name: json['name'] as String? ?? '',
      khasraNo: json['khasraNo'] as String? ?? '',
      address: json['address'] as String? ?? '',
      areaSqFt: (json['areaSqFt'] as num?)?.toDouble() ?? 0.0,
      ratePerSqFt: (json['ratePerSqFt'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0.0,
      narration: json['narration'] as String? ?? '',
      paymentDate: json['paymentDate'] as String? ?? '',
      paymentMode: json['paymentMode'] as String? ?? 'RTGS/NEFT',
      transactionNo: json['transactionNo'] as String? ?? '',
      transactionDate: json['transactionDate'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      bankBranch: json['bankBranch'] as String? ?? '',
      status: json['status'] as String? ?? 'Active',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kisanCode': kisanCode,
        'name': name,
        'khasraNo': khasraNo,
        'address': address,
        'areaSqFt': areaSqFt,
        'ratePerSqFt': ratePerSqFt,
        'paidAmount': paidAmount,
        'narration': narration,
        'paymentDate': paymentDate,
        'paymentMode': paymentMode,
        'transactionNo': transactionNo,
        'transactionDate': transactionDate,
        'bankName': bankName,
        'bankBranch': bankBranch,
        'status': status,
      };
}

class KisanLedgerTransaction {
  final String id;
  final String kisanCode;
  final String transactionDate;
  final String particular;
  final double amount;
  final String mode;
  final String narration;

  KisanLedgerTransaction({
    required this.id,
    required this.kisanCode,
    required this.transactionDate,
    required this.particular,
    required this.amount,
    required this.mode,
    required this.narration,
  });

  factory KisanLedgerTransaction.fromJson(Map<String, dynamic> json) {
    return KisanLedgerTransaction(
      id: json['id'] as String? ?? '',
      kisanCode: json['kisanCode'] as String? ?? '',
      transactionDate: json['transactionDate'] as String? ?? '',
      particular: json['particular'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      mode: json['mode'] as String? ?? 'RTGS/NEFT',
      narration: json['narration'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kisanCode': kisanCode,
        'transactionDate': transactionDate,
        'particular': particular,
        'amount': amount,
        'mode': mode,
        'narration': narration,
      };
}
