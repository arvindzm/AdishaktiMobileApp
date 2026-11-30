import 'dart:async';
import '../admin_kisan_models/kisan_model.dart';

/// Service handling backend data operations for Kisan Registration, List, and Ledger.
class KisanService {
  static final List<KisanRecord> _kisanDatabase = [
    KisanRecord(
      id: 'KSN-101',
      kisanCode: 'KSN-1001',
      name: 'Rameshwar Singh Patel',
      khasraNo: 'Khasra #142/1',
      address: 'Village Sector 4, Main Highway, City',
      areaSqFt: 12000.0,
      ratePerSqFt: 450.0,
      paidAmount: 2000000.0,
      narration: 'Initial agreement advance payment for Sector 4 land acquisition.',
      paymentDate: '15/01/2024',
      paymentMode: 'RTGS/NEFT',
      transactionNo: 'RTGS98112233',
      transactionDate: '15/01/2024',
      bankName: 'State Bank of India',
      bankBranch: 'Main Branch',
      status: 'Active',
    ),
    KisanRecord(
      id: 'KSN-102',
      kisanCode: 'KSN-1002',
      name: 'Harish Chandra Verma',
      khasraNo: 'Khasra #204/B',
      address: 'Phase 2, Outer Ring Road, City',
      areaSqFt: 8500.0,
      ratePerSqFt: 500.0,
      paidAmount: 2500000.0,
      narration: 'Part payment for Phase 2 Ring Road land acquisition.',
      paymentDate: '20/02/2024',
      paymentMode: 'Cheque',
      transactionNo: 'CHQ-501920',
      transactionDate: '20/02/2024',
      bankName: 'HDFC Bank',
      bankBranch: 'City Center',
      status: 'Active',
    ),
    KisanRecord(
      id: 'KSN-103',
      kisanCode: 'KSN-1003',
      name: 'Bhawani Shankar Sharma',
      khasraNo: 'Khasra #308/C',
      address: 'Block A, Express Way, City',
      areaSqFt: 15000.0,
      ratePerSqFt: 400.0,
      paidAmount: 3000000.0,
      narration: 'Advance deposit for Express Way extension plot.',
      paymentDate: '10/05/2024',
      paymentMode: 'RTGS/NEFT',
      transactionNo: 'RTGS50192833',
      transactionDate: '10/05/2024',
      bankName: 'ICICI Bank',
      bankBranch: 'Civil Lines',
      status: 'Active',
    ),
  ];

  static final Map<String, List<KisanLedgerTransaction>> _ledgerDatabase = {
    'KSN-1001': [
      KisanLedgerTransaction(id: 'TXN-101', kisanCode: 'KSN-1001', transactionDate: '15/01/2024', particular: 'Land Acquisition Agreement Advance', amount: 1500000.0, mode: 'RTGS/NEFT', narration: 'RTGS Ref: 98112233 - SBI Main Branch'),
      KisanLedgerTransaction(id: 'TXN-102', kisanCode: 'KSN-1001', transactionDate: '10/06/2024', particular: 'Second Installment Payment', amount: 500000.0, mode: 'Cheque', narration: 'Cheque No: 409182 - HDFC Bank'),
    ],
    'KSN-1002': [
      KisanLedgerTransaction(id: 'TXN-201', kisanCode: 'KSN-1002', transactionDate: '20/02/2024', particular: 'Phase 2 Land Advance', amount: 2500000.0, mode: 'Cheque', narration: 'Cheque No: 501920 - HDFC Bank'),
    ],
    'KSN-1003': [
      KisanLedgerTransaction(id: 'TXN-301', kisanCode: 'KSN-1003', transactionDate: '10/05/2024', particular: 'Express Way Plot Deposit', amount: 3000000.0, mode: 'RTGS/NEFT', narration: 'RTGS Ref: 50192833 - ICICI Bank'),
    ],
  };

  /// Registers a new Kisan record.
  static Future<bool> registerKisan(KisanRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _kisanDatabase.insert(0, record);

    // Create initial ledger entry
    _ledgerDatabase[record.kisanCode] = [
      KisanLedgerTransaction(
        id: 'TXN-${DateTime.now().millisecondsSinceEpoch}',
        kisanCode: record.kisanCode,
        transactionDate: record.paymentDate,
        particular: 'Initial Registration Advance',
        amount: record.paidAmount,
        mode: record.paymentMode,
        narration: record.narration,
      ),
    ];

    return true;
  }

  /// Fetches all Kisan records with optional search query.
  static Future<List<KisanRecord>> fetchKisanList({String? query}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (query == null || query.trim().isEmpty) {
      return _kisanDatabase;
    }
    final clean = query.trim().toLowerCase();
    return _kisanDatabase.where((k) =>
      k.name.toLowerCase().contains(clean) ||
      k.kisanCode.toLowerCase().contains(clean) ||
      k.khasraNo.toLowerCase().contains(clean) ||
      k.address.toLowerCase().contains(clean)
    ).toList();
  }

  /// Fetches a single Kisan details by Kisan Code.
  static Future<KisanRecord?> fetchKisanDetails(String kisanCode) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final clean = kisanCode.trim().toUpperCase();
    if (clean.isEmpty) return null;

    try {
      return _kisanDatabase.firstWhere((k) => k.kisanCode.toUpperCase() == clean);
    } catch (_) {
      // Dynamic fallback for non-empty ID
      if (_kisanDatabase.isNotEmpty) {
        return _kisanDatabase.first;
      }
      return null;
    }
  }

  /// Fetches ledger transactions for a specific Kisan Code.
  static Future<List<KisanLedgerTransaction>> fetchKisanLedger(String kisanCode) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final clean = kisanCode.trim().toUpperCase();
    if (_ledgerDatabase.containsKey(clean)) {
      return _ledgerDatabase[clean]!;
    }
    if (_ledgerDatabase.isNotEmpty) {
      return _ledgerDatabase.values.first;
    }
    return [];
  }
}
